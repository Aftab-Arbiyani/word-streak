import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

// ── Provider ──────────────────────────────────────────────────────────────────

/// MUST be overridden in [ProviderScope.overrides].
final consentServiceProvider = Provider<ConsentService>((ref) {
  throw StateError('consentServiceProvider must be overridden in ProviderScope.');
});

// ── Interface ─────────────────────────────────────────────────────────────────

abstract class ConsentService {
  /// True when the UMP status permits requesting ads.
  ///
  /// Valid after [requestConsent] has completed. Defaults to `true` so ads
  /// are not blocked if the consent check itself errors (acceptable for apps
  /// in non-EEA regions).
  bool get canRequestAds;

  /// Runs the full UMP consent update + form sequence.
  ///
  /// Call once at app startup (from [SplashScreen]) before [AdService.initialize].
  /// Idempotent — safe to call on every launch; the SDK shows the form only
  /// when consent has lapsed or is newly required.
  Future<void> requestConsent();

  /// Re-opens the UMP privacy options form from the Settings screen.
  ///
  /// Per Google Play policy, users must be able to change their consent at
  /// any time. The Settings "Privacy Options" entry calls this method.
  Future<void> showPrivacyOptionsForm();
}

// ── UMP implementation ────────────────────────────────────────────────────────

/// Production implementation using the Google UMP SDK (bundled in
/// `google_mobile_ads`).
///
/// ## GDPR / EEA behaviour
///   - In the EEA / UK: the consent form is shown on first launch and
///     whenever consent has expired or needs updating.
///   - Outside the EEA: [canRequestAds] is immediately `true`; no form appears.
///
/// ## Error handling
///   - Consent update errors: log + default [canRequestAds] to `true` so
///     ads work normally for users outside GDPR scope.
///   - Form errors: log + continue; a broken consent form must not block the
///     app or ad revenue.
///
/// ## Testing EEA flow
///   Add your test device hash to [ConsentDebugSettings.testDeviceHashIds]
///   and set [debugGeography] to [DebugGeography.debugGeographyEea] to
///   force the consent form in development.
class UmpConsentService implements ConsentService {
  bool _canRequestAds = true; // optimistic default

  @override
  bool get canRequestAds => _canRequestAds;

  @override
  Future<void> requestConsent() async {
    final completer = Completer<void>();

    final params = ConsentRequestParameters(
      // Uncomment to test EEA consent flow on any device:
      // consentDebugSettings: ConsentDebugSettings(
      //   testDeviceHashIds: ['YOUR_TEST_DEVICE_HASH'],
      //   debugGeography: DebugGeography.debugGeographyEea,
      // ),
    );

    ConsentInformation.instance.requestConsentInfoUpdate(
      params,
      () async {
        // Success: load and show the form if required by the SDK.
        try {
          await ConsentForm.loadAndShowConsentFormIfRequired(
            (FormError? error) {
              if (error != null) {
                debugPrint('[Consent] Form dismissed with error: ${error.message}');
              }
              _updateCanRequestAds();
              if (!completer.isCompleted) completer.complete();
            },
          );
        } catch (e) {
          debugPrint('[Consent] loadAndShowConsentFormIfRequired threw: $e');
          _canRequestAds = true; // allow ads on unexpected error
          if (!completer.isCompleted) completer.complete();
        }
      },
      (FormError error) {
        // Consent info update failed — common outside the EEA; allow ads.
        debugPrint('[Consent] requestConsentInfoUpdate failed: ${error.message}');
        _canRequestAds = true;
        if (!completer.isCompleted) completer.complete();
      },
    );

    return completer.future;
  }

  @override
  Future<void> showPrivacyOptionsForm() async {
    final completer = Completer<void>();
    ConsentForm.showPrivacyOptionsForm((FormError? error) {
      if (error != null) {
        debugPrint('[Consent] Privacy options form error: ${error.message}');
      }
      _updateCanRequestAds();
      if (!completer.isCompleted) completer.complete();
    });
    return completer.future;
  }

  Future<void> _updateCanRequestAds() async {
    try {
      _canRequestAds = await ConsentInformation.instance.canRequestAds();
    } catch (_) {
      _canRequestAds = true;
    }
  }
}
