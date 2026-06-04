import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/ads/ad_service.dart';
import '../../core/services/ads/consent_service.dart';
import '../../core/services/daily_selector_service.dart';
import '../../core/services/level_loader_service.dart';
import '../../core/services/streak_service.dart';
import '../home/home_screen.dart';

/// Real splash screen — loads all required data and handles consent before
/// navigating to [HomeScreen].
///
/// ## Startup sequence
///   1. Show animated logo (plays while loading proceeds in parallel).
///   2. Request UMP consent — may show the consent form as a system overlay.
///   3. Initialise AdMob (only if consent permits ad requests).
///   4. Warm up [allPuzzlesProvider] and [dailyPuzzleProvider] in parallel
///      with the consent/ads steps.
///   5. Run [StreakNotifier.checkOnOpen] (missed-day detection + freeze consume).
///   6. Enforce a 1.2 s minimum display time so the splash doesn't flash.
///   7. Fade-transition to [HomeScreen].
///
/// ## Error handling
/// Every step is wrapped in a catch — a broken consent flow, missing asset
/// file, or failed ad init must never prevent the app from starting.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _logoCtrl;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;

  @override
  void initState() {
    super.initState();

    _logoCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600))
      ..forward();

    _logoFade = CurvedAnimation(parent: _logoCtrl, curve: Curves.easeOut);
    _logoScale = Tween<double>(begin: 0.8, end: 1.0)
        .chain(CurveTween(curve: Curves.easeOut))
        .animate(_logoCtrl);

    WidgetsBinding.instance.addPostFrameCallback((_) => _startUp());
  }

  @override
  void dispose() {
    _logoCtrl.dispose();
    super.dispose();
  }

  Future<void> _startUp() async {
    final stopwatch = Stopwatch()..start();

    // ── Step 1: UMP consent ──────────────────────────────────────────────────
    try {
      await ref.read(consentServiceProvider).requestConsent();
    } catch (e) {
      debugPrint('[Splash] Consent error (non-fatal): $e');
    }

    // ── Step 2: AdMob init (consent-gated) ───────────────────────────────────
    try {
      final consent = ref.read(consentServiceProvider);
      if (consent.canRequestAds) {
        await ref.read(adServiceProvider).initialize();
      }
    } catch (e) {
      debugPrint('[Splash] AdMob init error (non-fatal): $e');
    }

    // ── Step 3: Warm up puzzle + daily providers ──────────────────────────────
    await Future.wait([
      ref.read(allPuzzlesProvider.future).catchError((_) => <dynamic>[]),
      ref.read(dailyPuzzleProvider.future).catchError((_) => null),
    ]);

    // ── Step 4: Streak missed-day check ──────────────────────────────────────
    try {
      await ref.read(streakNotifierProvider.notifier).checkOnOpen();
    } catch (e) {
      debugPrint('[Splash] Streak check error (non-fatal): $e');
    }

    // ── Step 5: Minimum display time ─────────────────────────────────────────
    const minDisplay = Duration(milliseconds: 1200);
    final elapsed = stopwatch.elapsed;
    if (elapsed < minDisplay) {
      await Future.delayed(minDisplay - elapsed);
    }

    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      PageRouteBuilder<void>(
        pageBuilder: (_, __, ___) => const HomeScreen(),
        transitionDuration: const Duration(milliseconds: 350),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colors.primary,
      body: Center(
        child: FadeTransition(
          opacity: _logoFade,
          child: ScaleTransition(
            scale: _logoScale,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: colors.onPrimary.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'W',
                    style: TextStyle(
                      fontSize: 56,
                      fontWeight: FontWeight.w900,
                      color: colors.onPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Word Streak',
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                        color: colors.onPrimary,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Daily word puzzles',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colors.onPrimary.withOpacity(0.7),
                      ),
                ),
                const SizedBox(height: 48),
                SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: colors.onPrimary.withOpacity(0.6),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
