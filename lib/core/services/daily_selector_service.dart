import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/word_puzzle.dart';
import '../constants/streak_constants.dart';

/// Loads the daily puzzle pool and selects today's puzzle deterministically.
///
/// ## Selection Algorithm
///
/// ```
/// epoch       = DateTime(StreakConstants.epochYear, epochMonth, epochDay)
///                         // 2024-01-01 — fixed forever, never change after launch
/// today       = DateTime(now.year, now.month, now.day)
///                         // local calendar date; time component stripped
/// daysSince   = today.difference(epoch).inDays
/// index       = ((daysSince % pool.length) + pool.length) % pool.length
/// puzzle      = pool[index]
/// ```
///
/// ## Properties
/// - **Deterministic:** same local calendar date → same puzzle index on every device.
/// - **Offline:** uses only the device clock; no network call or time server.
/// - **Timezone:** uses the local calendar date, so a user in Tokyo and a user
///   in New York may see different puzzles on the day boundary. This is
///   intentional — single-player, no leaderboard, offline-first.
/// - **Clock manipulation:** setting the clock forward shows a "future" puzzle;
///   backward shows a "past" puzzle. The app never crashes. Negative
///   `daysSince` values (dates before 2024-01-01) are handled by the
///   safe-modulo formula `((n % len) + len) % len`, which always yields
///   a valid non-negative index.
/// - **Pool growth:** adding entries to `daily.json` automatically extends the
///   repeat horizon. The repeat horizon in days ≈ pool size.
///
/// ## Error Handling
/// If the daily pool file is missing, malformed, or empty, [selectDailyPuzzle]
/// returns `null`. The caller (Daily screen) must handle null gracefully.
class DailySelectorService {
  const DailySelectorService();

  static const String _dailyAsset = 'assets/daily/daily.json';

  /// Returns today's puzzle, or `null` if the pool cannot be loaded.
  Future<WordPuzzle?> selectDailyPuzzle() async {
    final pool = await _loadDailyPool();
    if (pool.isEmpty) return null;
    final index = _indexForToday(pool.length);
    return pool[index];
  }

  /// Returns the full daily pool in declaration order.
  ///
  /// Useful for admin/debug tooling to inspect what puzzle falls on which date.
  Future<List<WordPuzzle>> loadDailyPool() => _loadDailyPool();

  // ── Private helpers ───────────────────────────────────────────────────────

  Future<List<WordPuzzle>> _loadDailyPool() async {
    try {
      final raw = await rootBundle.loadString(_dailyAsset);
      final decoded = json.decode(raw);

      if (decoded is! List) {
        debugPrint('[DailySelector] daily.json: expected a JSON array at root');
        return [];
      }

      final pool = <WordPuzzle>[];
      for (final item in decoded) {
        if (item is! Map<String, dynamic>) continue;
        try {
          pool.add(WordPuzzle.fromJson(item));
        } catch (e) {
          debugPrint('[DailySelector] Skipped bad entry in daily.json: $e');
        }
      }

      if (pool.isEmpty) {
        debugPrint('[DailySelector] daily.json parsed but contained 0 valid entries');
      }

      return pool;
    } catch (e, st) {
      debugPrint('[DailySelector] Failed to load daily.json: $e\n$st');
      return [];
    }
  }

  /// Computes the puzzle index for today's local calendar date.
  ///
  /// Uses the safe-modulo form `((n % len) + len) % len` to handle
  /// negative values (dates before the epoch) without crashing.
  static int _indexForToday(int poolLength) {
    final epoch = DateTime(
      StreakConstants.epochYear,
      StreakConstants.epochMonth,
      StreakConstants.epochDay,
    );
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final daysSinceEpoch = today.difference(epoch).inDays;
    return ((daysSinceEpoch % poolLength) + poolLength) % poolLength;
  }

  /// Returns the puzzle index for a specific date.
  ///
  /// Useful for testing that the algorithm produces the expected result
  /// without manipulating the system clock.
  static int indexForDate(DateTime date, int poolLength) {
    final epoch = DateTime(
      StreakConstants.epochYear,
      StreakConstants.epochMonth,
      StreakConstants.epochDay,
    );
    final day = DateTime(date.year, date.month, date.day);
    final daysSinceEpoch = day.difference(epoch).inDays;
    return ((daysSinceEpoch % poolLength) + poolLength) % poolLength;
  }
}

// ── Riverpod providers ────────────────────────────────────────────────────────

final dailySelectorServiceProvider = Provider<DailySelectorService>((ref) {
  return const DailySelectorService();
});

/// Today's daily puzzle. Resolves to `null` if the pool is empty or corrupt.
final dailyPuzzleProvider = FutureProvider<WordPuzzle?>((ref) {
  return ref.read(dailySelectorServiceProvider).selectDailyPuzzle();
});

/// The full daily pool — primarily for debug/tooling use.
final dailyPoolProvider = FutureProvider<List<WordPuzzle>>((ref) {
  return ref.read(dailySelectorServiceProvider).loadDailyPool();
});
