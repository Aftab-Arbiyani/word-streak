import 'package:flutter/foundation.dart';

/// AdMob configuration constants.
///
/// ─────────────────────────────────────────────────────────────────────────────
/// BEFORE RELEASE — mandatory checklist:
///   1. Replace every `TODO_REPLACE_*` value below with your live AdMob IDs.
///   2. Confirm that [isDebugMode] resolves to `false` in your release build
///      (it uses Flutter's `kDebugMode` constant, so it will automatically).
///   3. Review the audience stance in README.md → "AdMob & Audience Policy"
///      and set [childDirectedTreatment] accordingly.
///   4. Verify current UMP/Families requirements against AdMob docs —
///      policies change and this file is not auto-updated.
/// ─────────────────────────────────────────────────────────────────────────────
abstract final class AdConstants {
  // ── Environment ───────────────────────────────────────────────────────────

  /// True during debug builds. Ad unit IDs automatically switch to test IDs
  /// when true, preventing accidental self-clicks (which can cause a permanent
  /// AdMob ban).
  static bool get isDebugMode => kDebugMode;

  // ── Android App ID ────────────────────────────────────────────────────────
  // Set this in android/app/src/main/AndroidManifest.xml as well:
  //   <meta-data android:name="com.google.android.gms.ads.APPLICATION_ID"
  //              android:value="<YOUR_APP_ID>" />
  static const String androidAppId =
      'ca-app-pub-3940256099942544~3347511713'; // TODO_REPLACE_LIVE_ANDROID_APP_ID

  // ── iOS App ID (hook for future iOS support) ──────────────────────────────
  // ATT HOOK: When iOS is added, you MUST request App Tracking Transparency
  // permission BEFORE initialising ads. See README.md → "iOS ATT Hook".
  static const String iosAppId =
      'ca-app-pub-3940256099942544~1458002511'; // TODO_REPLACE_LIVE_IOS_APP_ID

  // ── Ad Unit IDs ───────────────────────────────────────────────────────────
  // Google's public test IDs are used in debug mode. Never click your own live
  // ads in development — register a test device in the AdMob console instead.

  static String get bannerAdUnitId => isDebugMode
      ? 'ca-app-pub-3940256099942544/6300978111' // Google test banner
      : 'TODO_REPLACE_LIVE_BANNER_ID';

  static String get interstitialAdUnitId => isDebugMode
      ? 'ca-app-pub-3940256099942544/1033173712' // Google test interstitial
      : 'TODO_REPLACE_LIVE_INTERSTITIAL_ID';

  static String get rewardedAdUnitId => isDebugMode
      ? 'ca-app-pub-3940256099942544/5224354917' // Google test rewarded
      : 'TODO_REPLACE_LIVE_REWARDED_ID';

  // ── Audience / child-directed treatment ──────────────────────────────────
  // See README.md → "AdMob & Audience Policy" for the full rationale.
  // false = general audience (13+); true = child-directed (restricts ad formats).
  static const bool childDirectedTreatment = false; // TODO: confirm before release

  // ── Package names ─────────────────────────────────────────────────────────
  // Reserve these in the Play Console BEFORE publishing either app.
  // The cross-promo install-detection and store URLs depend on them being final.
  // If a name changes, BOTH apps' cross_promo.json must be updated.
  //
  // TODO: replace placeholders with your reserved Play Console package names.
  static const String wordStreakPackage  = 'com.yourstudio.wordstreak';
  static const String emojiGuessPackage  = 'com.yourstudio.emojiguess';

  // ── Privacy Policy ────────────────────────────────────────────────────────
  // Google Play requires a hosted privacy policy for any app using ads or the
  // advertising ID. This URL is opened from Settings → Privacy Policy.
  // It cannot be an in-app text screen — it must be a real hosted page.
  static const String privacyPolicyUrl =
      'https://TODO_REPLACE_YOUR_PRIVACY_POLICY_URL';
}
