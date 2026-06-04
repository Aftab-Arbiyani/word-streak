import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../constants/ad_constants.dart';
import '../../constants/economy_constants.dart';

// ── Provider ──────────────────────────────────────────────────────────────────

/// MUST be overridden in [ProviderScope.overrides] before first use.
///
/// ```dart
/// final adService = AdMobAdService();
/// ProviderScope(overrides: [adServiceProvider.overrideWithValue(adService)])
/// ```
final adServiceProvider = Provider<AdService>((ref) {
  throw StateError('adServiceProvider must be overridden in ProviderScope.');
});

// ── Interface ─────────────────────────────────────────────────────────────────

/// Ad service interface. All feature code depends on this — never on the
/// concrete [AdMobAdService] — so tests can inject [NullAdService].
abstract class AdService {
  /// Initialise AdMob and pre-load the first rewarded + interstitial ads.
  /// Call AFTER [ConsentService.requestConsent] has completed.
  Future<void> initialize();

  /// True when a rewarded ad is loaded and ready to show.
  bool get isRewardedAdReady;

  /// True when an interstitial ad is loaded and ready to show.
  bool get isInterstitialAdReady;

  /// Shows a rewarded ad.
  ///
  /// [onRewarded] is called with the coin amount when the user earns the
  /// reward. Returns `true` if the ad was shown, `false` if not available.
  Future<bool> showRewardedAd({
    required void Function(int coins) onRewarded,
  });

  /// Shows an interstitial ad between practice levels.
  ///
  /// [onDismissed] is always called — immediately if no ad is available, or
  /// after the ad closes. This guarantees navigation always proceeds.
  /// Returns `true` if an ad was shown.
  Future<bool> showInterstitialAd({required VoidCallback onDismissed});
}

// ── Null implementation ───────────────────────────────────────────────────────

/// Safe no-op implementation used in tests or when ads are disabled.
class NullAdService implements AdService {
  const NullAdService();

  @override Future<void> initialize() async {}
  @override bool get isRewardedAdReady => false;
  @override bool get isInterstitialAdReady => false;

  @override
  Future<bool> showRewardedAd({required void Function(int) onRewarded}) async =>
      false;

  @override
  Future<bool> showInterstitialAd({required VoidCallback onDismissed}) async {
    onDismissed(); // navigation always proceeds
    return false;
  }
}

// ── AdMob implementation ──────────────────────────────────────────────────────

/// Production AdMob ad service.
///
/// ## Ad lifecycle
///   1. [initialize] is called from [SplashScreen] after UMP consent resolves.
///   2. Rewarded and interstitial ads are pre-loaded immediately after init.
///   3. After each ad is shown (or fails to show), the next one is pre-loaded
///      automatically so an ad is ready by the time the player needs it again.
///   4. Load failures retry after [_retryDelay] to avoid hammering the network.
///
/// ## Thread safety
/// All callbacks fire on the main isolate. The guards [_loadingRewarded] and
/// [_loadingInterstitial] prevent duplicate simultaneous load requests.
class AdMobAdService implements AdService {
  RewardedAd? _rewardedAd;
  InterstitialAd? _interstitialAd;
  bool _loadingRewarded = false;
  bool _loadingInterstitial = false;

  static const Duration _retryDelay = Duration(minutes: 1);

  @override
  bool get isRewardedAdReady => _rewardedAd != null;

  @override
  bool get isInterstitialAdReady => _interstitialAd != null;

  @override
  Future<void> initialize() async {
    await MobileAds.instance.initialize();

    if (AdConstants.childDirectedTreatment) {
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(
          tagForChildDirectedTreatment: TagForChildDirectedTreatment.yes,
        ),
      );
    }

    // Pre-load both ad types — fire-and-forget; errors are handled inside.
    unawaited(_loadRewardedAd());
    unawaited(_loadInterstitialAd());
  }

  // ── Rewarded ad ─────────────────────────────────────────────────────────────

  Future<void> _loadRewardedAd() async {
    if (_loadingRewarded || _rewardedAd != null) return;
    _loadingRewarded = true;

    await RewardedAd.load(
      adUnitId: AdConstants.rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _loadingRewarded = false;
          debugPrint('[Ads] Rewarded ad loaded.');
        },
        onAdFailedToLoad: (error) {
          _loadingRewarded = false;
          debugPrint('[Ads] Rewarded failed to load: $error. Retrying in 1 min.');
          Future.delayed(_retryDelay, _loadRewardedAd);
        },
      ),
    );
  }

  @override
  Future<bool> showRewardedAd({
    required void Function(int coins) onRewarded,
  }) async {
    if (_rewardedAd == null) return false;

    final completer = Completer<bool>();
    bool rewarded = false;

    _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _rewardedAd = null;
        unawaited(_loadRewardedAd()); // pre-load next
        if (rewarded) onRewarded(EconomyConstants.coinsPerRewardedAd);
        if (!completer.isCompleted) completer.complete(rewarded);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('[Ads] Rewarded failed to show: $error');
        ad.dispose();
        _rewardedAd = null;
        unawaited(_loadRewardedAd());
        if (!completer.isCompleted) completer.complete(false);
      },
    );

    // show() is NOT awaited — it starts showing and returns immediately.
    // Completion is signalled via fullScreenContentCallback.
    unawaited(
      _rewardedAd!.show(
        onUserEarnedReward: (_, __) {
          rewarded = true;
        },
      ),
    );

    return completer.future;
  }

  // ── Interstitial ad ─────────────────────────────────────────────────────────

  Future<void> _loadInterstitialAd() async {
    if (_loadingInterstitial || _interstitialAd != null) return;
    _loadingInterstitial = true;

    await InterstitialAd.load(
      adUnitId: AdConstants.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _loadingInterstitial = false;
          debugPrint('[Ads] Interstitial ad loaded.');
        },
        onAdFailedToLoad: (error) {
          _loadingInterstitial = false;
          debugPrint('[Ads] Interstitial failed to load: $error. Retrying in 1 min.');
          Future.delayed(_retryDelay, _loadInterstitialAd);
        },
      ),
    );
  }

  @override
  Future<bool> showInterstitialAd({required VoidCallback onDismissed}) async {
    if (_interstitialAd == null) {
      onDismissed(); // no ad — proceed immediately
      return false;
    }

    final completer = Completer<bool>();

    _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _interstitialAd = null;
        unawaited(_loadInterstitialAd()); // pre-load next
        onDismissed();
        if (!completer.isCompleted) completer.complete(true);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('[Ads] Interstitial failed to show: $error');
        ad.dispose();
        _interstitialAd = null;
        unawaited(_loadInterstitialAd());
        onDismissed(); // proceed without ad
        if (!completer.isCompleted) completer.complete(false);
      },
    );

    unawaited(_interstitialAd!.show());
    return completer.future;
  }
}
