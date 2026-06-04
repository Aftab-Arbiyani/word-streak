import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Thin analytics interface with a no-op default.
///
/// All feature code calls this interface. To plug in a real provider (e.g.
/// Firebase Analytics, Mixpanel, Amplitude), replace [NullAnalyticsService]
/// in [analyticsServiceProvider] with your implementation — no feature code
/// changes needed.
///
/// Events map 1-to-1 with the retention and monetisation funnels:
///   - Daily funnel: daily_start → daily_complete → streak_extended / streak_broken
///   - Economy funnel: hint_used, ad_rewarded (see cost vs ad-path rate)
///   - Retention: streak_freeze_used (shows coin-sink usage)
///   - Cross-promo: cross_promo_click (measures sibling-app referral)
abstract class AnalyticsService {
  // ── Daily challenge ───────────────────────────────────────────────────────

  Future<void> logDailyStart({required int puzzleId});

  Future<void> logDailyComplete({
    required int puzzleId,
    required int secondsElapsed,
    required int coinsEarned,
  });

  // ── Streak ────────────────────────────────────────────────────────────────

  Future<void> logStreakExtended({required int newStreakLength});

  Future<void> logStreakBroken({required int previousStreakLength});

  Future<void> logStreakFreezeUsed({required int streakLength});

  // ── Practice levels ───────────────────────────────────────────────────────

  Future<void> logLevelStart({
    required int levelId,
    required String category,
    required String difficulty,
  });

  Future<void> logLevelComplete({
    required int levelId,
    required int coinsEarned,
    required int secondsElapsed,
  });

  // ── Hints ─────────────────────────────────────────────────────────────────

  Future<void> logHintUsed({
    required int levelId,
    required String hintType, // 'reveal_letter' | 'remove_wrong' | 'skip'
    required int coinCost,
    required bool paidWithAd,
  });

  // ── Ads ───────────────────────────────────────────────────────────────────

  Future<void> logAdShown({
    required String adType, // 'interstitial' | 'rewarded'
    required String adUnitId,
  });

  Future<void> logAdRewarded({
    required String adUnitId,
    required int coinsEarned,
  });

  // ── Navigation ────────────────────────────────────────────────────────────

  Future<void> logScreenView({required String screenName});

  // ── Cross-promotion ───────────────────────────────────────────────────────

  /// Fired when the player taps a cross-promo card.
  ///
  /// [siblingAppId] matches [SiblingApp.id] from the config.
  /// [placement] is one of: `'home'` | `'settings'` | `'ad_fallback'`.
  Future<void> logCrossPromoClick({
    required String siblingAppId,
    required String placement,
  });
}

// ── No-op implementation ──────────────────────────────────────────────────────

/// Safe default when no analytics provider is configured.
class NullAnalyticsService implements AnalyticsService {
  const NullAnalyticsService();

  @override
  Future<void> logDailyStart({required int puzzleId}) async {}

  @override
  Future<void> logDailyComplete({
    required int puzzleId,
    required int secondsElapsed,
    required int coinsEarned,
  }) async {}

  @override
  Future<void> logStreakExtended({required int newStreakLength}) async {}

  @override
  Future<void> logStreakBroken({required int previousStreakLength}) async {}

  @override
  Future<void> logStreakFreezeUsed({required int streakLength}) async {}

  @override
  Future<void> logLevelStart({
    required int levelId,
    required String category,
    required String difficulty,
  }) async {}

  @override
  Future<void> logLevelComplete({
    required int levelId,
    required int coinsEarned,
    required int secondsElapsed,
  }) async {}

  @override
  Future<void> logHintUsed({
    required int levelId,
    required String hintType,
    required int coinCost,
    required bool paidWithAd,
  }) async {}

  @override
  Future<void> logAdShown({
    required String adType,
    required String adUnitId,
  }) async {}

  @override
  Future<void> logAdRewarded({
    required String adUnitId,
    required int coinsEarned,
  }) async {}

  @override
  Future<void> logScreenView({required String screenName}) async {}

  @override
  Future<void> logCrossPromoClick({
    required String siblingAppId,
    required String placement,
  }) async {}
}

// ── Riverpod provider ─────────────────────────────────────────────────────────

final analyticsServiceProvider = Provider<AnalyticsService>((ref) {
  return const NullAnalyticsService();
  // Replace with your real implementation, e.g.:
  // return FirebaseAnalyticsService();
});
