import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/economy_constants.dart';

// ── Provider ──────────────────────────────────────────────────────────────────

/// Synchronous provider — MUST be overridden in [ProviderScope.overrides]
/// after [SharedPreferences.getInstance()] resolves in [main()].
///
/// ```dart
/// void main() async {
///   WidgetsFlutterBinding.ensureInitialized();
///   final prefs = await SharedPreferences.getInstance();
///   runApp(ProviderScope(
///     overrides: [storageServiceProvider.overrideWithValue(StorageService(prefs))],
///     child: const WordStreakApp(),
///   ));
/// }
/// ```
final storageServiceProvider = Provider<StorageService>((ref) {
  throw StateError(
    'storageServiceProvider has not been overridden. '
    'Override it in ProviderScope before calling runApp().',
  );
});

// ── StorageService ────────────────────────────────────────────────────────────

/// Typed wrapper around [SharedPreferences].
///
/// All game state lives in flat key-value storage (coins, streak, completed
/// levels, settings). Each getter falls back to a safe default if the key is
/// missing or corrupt — the app never crashes due to a bad persisted value.
///
/// ## Key namespacing
/// All keys use the `ws_` prefix so they do not collide if SharedPreferences
/// is ever shared with a platform plugin.
class StorageService {
  StorageService(this._prefs);

  final SharedPreferences _prefs;

  // ── Key constants ─────────────────────────────────────────────────────────
  static const String _kCoins              = 'ws_coins';
  static const String _kStreak             = 'ws_streak';
  static const String _kLastDailyDate      = 'ws_last_daily_date';
  static const String _kStreakFreeze       = 'ws_streak_freeze';
  static const String _kCompletedLevels    = 'ws_completed_levels';
  static const String _kSettingsSound      = 'ws_sound';
  static const String _kSettingsMusic      = 'ws_music';
  static const String _kPracticeCount      = 'ws_practice_interstitial';

  // ── Coins ─────────────────────────────────────────────────────────────────

  int get coinBalance =>
      _safeInt(_kCoins, EconomyConstants.startingCoins).clamp(0, 9999999);

  Future<void> setCoinBalance(int value) =>
      _prefs.setInt(_kCoins, value.clamp(0, 9999999));

  Future<void> addCoins(int amount) =>
      setCoinBalance(coinBalance + amount);

  /// Deducts [amount] from balance. Returns `true` if successful,
  /// `false` if the balance was insufficient (no change made).
  Future<bool> spendCoins(int amount) async {
    if (coinBalance < amount) return false;
    await setCoinBalance(coinBalance - amount);
    return true;
  }

  // ── Streak ────────────────────────────────────────────────────────────────

  int get currentStreak => _safeInt(_kStreak, 0).clamp(0, 9999999);

  Future<void> setCurrentStreak(int value) =>
      _prefs.setInt(_kStreak, value.clamp(0, 9999999));

  /// ISO-8601 date string of the last calendar day the daily was completed,
  /// e.g. `"2024-06-01"`. `null` if the daily has never been completed.
  String? get lastDailyCompletedDate => _prefs.getString(_kLastDailyDate);

  Future<void> setLastDailyCompletedDate(String isoDate) =>
      _prefs.setString(_kLastDailyDate, isoDate);

  bool get streakFreezeAvailable => _prefs.getBool(_kStreakFreeze) ?? false;

  Future<void> setStreakFreezeAvailable(bool value) =>
      _prefs.setBool(_kStreakFreeze, value);

  // ── Completed practice levels ─────────────────────────────────────────────

  /// Returns the set of practice puzzle IDs the player has completed.
  /// Stored as a comma-separated string: `"1,5,12,47"`.
  Set<int> get completedLevelIds {
    try {
      final raw = _prefs.getString(_kCompletedLevels) ?? '';
      if (raw.isEmpty) return {};
      return raw.split(',').map(int.tryParse).whereType<int>().toSet();
    } catch (_) {
      return {};
    }
  }

  Future<void> addCompletedLevelId(int id) async {
    final ids = completedLevelIds..add(id);
    await _prefs.setString(_kCompletedLevels, ids.join(','));
  }

  // ── Settings ──────────────────────────────────────────────────────────────

  bool get soundEnabled => _prefs.getBool(_kSettingsSound) ?? true;
  Future<void> setSoundEnabled(bool value) => _prefs.setBool(_kSettingsSound, value);

  bool get musicEnabled => _prefs.getBool(_kSettingsMusic) ?? true;
  Future<void> setMusicEnabled(bool value) => _prefs.setBool(_kSettingsMusic, value);

  // ── Interstitial counter ──────────────────────────────────────────────────

  /// Number of practice levels completed since the last interstitial was shown.
  int get practiceLevelsSinceInterstitial =>
      _safeInt(_kPracticeCount, 0);

  Future<void> setPracticeLevelsSinceInterstitial(int value) =>
      _prefs.setInt(_kPracticeCount, value.clamp(0, 9999));

  // ── Reset ─────────────────────────────────────────────────────────────────

  /// Resets all game progress to defaults. Called by Settings → Reset Progress.
  /// Preserves sound/music preferences. Never throws.
  Future<void> resetProgress() async {
    try {
      await Future.wait([
        _prefs.remove(_kCoins),
        _prefs.remove(_kStreak),
        _prefs.remove(_kLastDailyDate),
        _prefs.remove(_kStreakFreeze),
        _prefs.remove(_kCompletedLevels),
        _prefs.remove(_kPracticeCount),
      ]);
    } catch (_) {}
  }

  // ── Private helpers ───────────────────────────────────────────────────────

  int _safeInt(String key, int fallback) {
    try {
      return _prefs.getInt(key) ?? fallback;
    } catch (_) {
      return fallback;
    }
  }
}
