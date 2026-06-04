import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/services/ads/ad_service.dart';
import 'core/services/ads/consent_service.dart';
import 'core/storage/storage_service.dart';
import 'features/splash/splash_screen.dart';

/// App entry point.
///
/// Three services are awaited / created before [runApp] so they can be
/// injected synchronously via [ProviderScope.overrides]:
///   1. [StorageService]  — wraps [SharedPreferences] (async init).
///   2. [AdMobAdService]  — created eagerly; [initialize] is called later from
///                          [SplashScreen] AFTER UMP consent resolves.
///   3. [UmpConsentService] — stateless until [requestConsent] is called from
///                            [SplashScreen].
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final storage = StorageService(prefs);
  final adService = AdMobAdService();
  final consentService = UmpConsentService();

  runApp(
    ProviderScope(
      overrides: [
        storageServiceProvider.overrideWithValue(storage),
        adServiceProvider.overrideWithValue(adService),
        consentServiceProvider.overrideWithValue(consentService),
      ],
      child: const WordStreakApp(),
    ),
  );
}

class WordStreakApp extends StatelessWidget {
  const WordStreakApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Word Streak',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2D7DD2),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
    );
  }
}
