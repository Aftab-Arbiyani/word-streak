import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/economy_constants.dart';
import '../constants/streak_constants.dart';
import '../storage/storage_service.dart';

// ── Data classes ──────────────────────────────────────────────────────────────

/// Carries the outcome of completing a daily puzzle.
/// Passed directly to [StreakCelebrationOverlay] so it knows what to display.
class DailySolveResult {
  const DailySolveResult({
    required this.newStreak,
    required this.previousStreak,
    required this.coinsFromDaily,
    required this.coinsFromMilestone,
  });

  final int newStreak;
  final int previousStreak;
  final int coinsFromDaily;

  /// 0 unless a milestone was hit on this exact solve.
  final int coinsFromMilestone;

  bool get hitMilestone => coinsFromMilestone > 0;
  int get totalCoins => coinsFromDaily + coinsFromMilestone;
  int get milestoneDay => newStreak; // which milestone was reached
}

// ── Immutable state ───────────────────────────────────────────────────────────

/// Persisted streak state, mirroring what is stored in [StorageService].
@immutable
class StreakState {
  const StreakState({
    required this.currentStreak,
    required this.lastDailyCompletedDate,
    required this.streakFreezeAvailable,
    required this.isLoaded,
  });

  const StreakState.initial()
      : currentStreak = 0,
        lastDailyCompletedDate = null,
        streakFreezeAvailable = false,
        isLoaded = false;

  final int currentStreak;

  /// Local date of the last completed daily puzzle, `"YYYY-MM-DD"`.
  /// `null` if the daily has never been completed.
  final String? lastDailyCompletedDate;

  final bool streakFreezeAvailable;

  /// False until [StreakNotifier.loadFromStorage] runs; guards the UI from
  /// showing stale zeroes before the first read completes.
  final bool isLoaded;

  // ── Derived ────────────────────────────────────────────────────────────────

  /// True if today's daily puzzle has already been completed this session
  /// (based on the stored completion date matching today's local date).
  bool get isCompletedToday {
    if (lastDailyCompletedDate == null) return false;
    return lastDailyCompletedDate == _dateString(DateTime.now());
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  static String _dateString(DateTime dt) {
    return '${dt.year}-'
        '${dt.month.toString().padLeft(2, '0')}-'
        '${dt.day.toString().padLeft(2, '0')}';
  }

  static String get todayString => _dateString(DateTime.now());

  static String dateStringFor(DateTime dt) => _dateString(dt);

  StreakState copyWith({
    int? currentStreak,
    String? lastDailyCompletedDate,
    bool? streakFreezeAvailable,
    bool? isLoaded,
  }) {
    return StreakState(
      currentStreak: currentStreak ?? this.currentStreak,
      lastDailyCompletedDate:
          lastDailyCompletedDate ?? this.lastDailyCompletedDate,
      streakFreezeAvailable:
          streakFreezeAvailable ?? this.streakFreezeAvailable,
      isLoaded: isLoaded ?? this.isLoaded,
    );
  }
}

// ── Notifier ──────────────────────────────────────────────────────────────────

/// Manages the daily streak lifecycle.
///
/// ## Responsibilities
/// 1. Load streak data from [StorageService] on startup.
/// 2. [checkOnOpen]: detect missed days and apply / consume a Streak Freeze.
/// 3. [onDailySolved]: increment streak, award coins, fire milestone bonus.
/// 4. [purchaseStreakFreeze]: deduct coins and activate a freeze.
///
/// ## Streak rules
/// - Completing today's puzzle: streak + 1.
/// - Missing a day: streak resets to 0 (unless a freeze is active — see below).
/// - Streak Freeze covers exactly ONE missed day. It is consumed automatically
///   the next time the app is opened after the miss.
/// - Completing the daily twice in one calendar day: idempotent (no-op).
///
/// ## Clock / timezone notes
/// - All comparisons use the local device calendar date (time stripped).
/// - If the user sets their clock forward or backward, the computed date
///   changes accordingly. The app never crashes; edge-case behaviour is
///   documented in README → "Daily Challenge & Streak System".
class StreakNotifier extends StateNotifier<StreakState> {
  StreakNotifier(this._storage) : super(const StreakState.initial());

  final StorageService _storage;

  // ── Startup ───────────────────────────────────────────────────────────────

  /// Synchronously reads persisted state into memory.
  /// Called once, immediately after the provider is created.
  void loadFromStorage() {
    state = StreakState(
      currentStreak: _storage.currentStreak,
      lastDailyCompletedDate: _storage.lastDailyCompletedDate,
      streakFreezeAvailable: _storage.streakFreezeAvailable,
      isLoaded: true,
    );
  }

  // ── On app open ───────────────────────────────────────────────────────────

  /// Call once each time the app comes to the foreground.
  ///
  /// Detects missed days and either:
  ///   - Consumes a Streak Freeze (if the player missed exactly 1 day and
  ///     has a freeze active), or
  ///   - Resets the streak to 0.
  ///
  /// Idempotent — safe to call multiple times per session.
  Future<void> checkOnOpen() async {
    if (!state.isLoaded) loadFromStorage();

    final lastDate = state.lastDailyCompletedDate;
    if (lastDate == null) return; // never played daily — nothing to check

    final today = DateTime.now();
    final todayStr = StreakState.todayString;
    if (lastDate == todayStr) return; // already completed today — streak is fine

    DateTime lastDateTime;
    try {
      lastDateTime = DateTime.parse(lastDate);
    } catch (_) {
      // Corrupt date string — reset gracefully
      await _resetStreak();
      return;
    }

    final todayMidnight = DateTime(today.year, today.month, today.day);
    final daysDiff = todayMidnight
        .difference(DateTime(lastDateTime.year, lastDateTime.month, lastDateTime.day))
        .inDays;

    if (daysDiff <= 0) return; // clock went backward — don't penalise
    if (daysDiff == 1) return; // missed today not yet — streak intact

    // daysDiff >= 2: at least one calendar day was missed.
    if (daysDiff == 2 && state.streakFreezeAvailable && state.currentStreak > 0) {
      // Consume the freeze. Treat the missed day as "completed" by advancing
      // lastDailyCompletedDate to yesterday, so subsequent checkOnOpen calls
      // see daysDiff == 1 and do nothing.
      final yesterday = DateTime(today.year, today.month, today.day - 1);
      final yesterdayStr = StreakState.dateStringFor(yesterday);

      await _storage.setLastDailyCompletedDate(yesterdayStr);
      await _storage.setStreakFreezeAvailable(false);

      state = state.copyWith(
        lastDailyCompletedDate: yesterdayStr,
        streakFreezeAvailable: false,
      );
      debugPrint('[Streak] Freeze consumed — streak of ${state.currentStreak} preserved.');
      return;
    }

    // No freeze or too many days missed — break the streak.
    await _resetStreak();
    debugPrint('[Streak] Streak broken (daysDiff=$daysDiff).');
  }

  // ── Daily solved ──────────────────────────────────────────────────────────

  /// Call when the daily puzzle is completed.
  ///
  /// Increments the streak, awards coins (daily + any milestone bonus), and
  /// persists everything. Returns a [DailySolveResult] describing what happened
  /// so the celebration overlay knows exactly what to display.
  ///
  /// Idempotent: if today's daily was already marked as completed, returns a
  /// result with `coinsFromDaily == 0` (no double-awarding).
  Future<DailySolveResult> onDailySolved() async {
    if (!state.isLoaded) loadFromStorage();

    final todayStr = StreakState.todayString;

    // Guard against double-awarding (e.g. if called twice somehow)
    if (state.lastDailyCompletedDate == todayStr) {
      return DailySolveResult(
        newStreak: state.currentStreak,
        previousStreak: state.currentStreak,
        coinsFromDaily: 0,
        coinsFromMilestone: 0,
      );
    }

    final prevStreak = state.currentStreak;
    final newStreak = prevStreak + 1;

    // Award coins
    final dailyCoins = EconomyConstants.coinsPerDailyPuzzle;
    final milestoneCoins = StreakConstants.milestoneRewards[newStreak] ?? 0;
    final totalCoins = dailyCoins + milestoneCoins;

    // Persist
    await Future.wait([
      _storage.setCurrentStreak(newStreak),
      _storage.setLastDailyCompletedDate(todayStr),
      _storage.addCoins(totalCoins),
    ]);

    // Update in-memory state
    state = state.copyWith(
      currentStreak: newStreak,
      lastDailyCompletedDate: todayStr,
    );

    if (milestoneCoins > 0) {
      debugPrint('[Streak] Milestone at day $newStreak — +$milestoneCoins coins.');
    }

    return DailySolveResult(
      newStreak: newStreak,
      previousStreak: prevStreak,
      coinsFromDaily: dailyCoins,
      coinsFromMilestone: milestoneCoins,
    );
  }

  // ── Streak Freeze purchase ────────────────────────────────────────────────

  /// Deducts coins and activates a Streak Freeze.
  ///
  /// Returns `true` if the purchase succeeded.
  /// Returns `false` if: already owns a freeze, or insufficient coins.
  Future<bool> purchaseStreakFreeze() async {
    if (state.streakFreezeAvailable) return false; // already have one

    final success =
        await _storage.spendCoins(StreakConstants.streakFreezeCost);
    if (!success) return false;

    await _storage.setStreakFreezeAvailable(true);
    state = state.copyWith(streakFreezeAvailable: true);
    debugPrint('[Streak] Freeze purchased.');
    return true;
  }

  // ── Private helpers ───────────────────────────────────────────────────────

  Future<void> _resetStreak() async {
    await _storage.setCurrentStreak(0);
    state = state.copyWith(currentStreak: 0);
  }
}

// ── Providers ─────────────────────────────────────────────────────────────────

final streakNotifierProvider =
    StateNotifierProvider<StreakNotifier, StreakState>((ref) {
  final storage = ref.read(storageServiceProvider);
  return StreakNotifier(storage)..loadFromStorage();
});
