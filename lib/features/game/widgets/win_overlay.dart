import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/economy_constants.dart';
import '../game_controller.dart';
import '../game_state.dart';

/// Full-screen celebration overlay shown when [GameState.isWon] becomes true.
///
/// ## Animation sequence
///   1. Background scrim fades in (300 ms).
///   2. Card slides up from below and scales in (350 ms, slight overshoot).
///   3. Confetti dots scatter (CSS-style keyframe via [TweenSequence]).
///
/// ## M3 hook
/// The "Continue" button currently just pops the screen. In M3 it will trigger
/// [StreakController.onPuzzleSolved] to update the streak, award coins, and
/// fire analytics before navigating.
///
/// The [coinsEarned] value shown is a read-only display; actual coin mutation
/// is wired in M4 alongside the full economy layer.
class WinOverlay extends ConsumerStatefulWidget {
  const WinOverlay({
    required this.args,
    required this.onContinue,
    super.key,
  });

  final GameArgs args;

  /// Called when the player taps "Continue". Navigation is the caller's
  /// responsibility so this widget stays reusable across daily and practice.
  final VoidCallback onContinue;

  @override
  ConsumerState<WinOverlay> createState() => _WinOverlayState();
}

class _WinOverlayState extends ConsumerState<WinOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _scrimCtrl;
  late final AnimationController _cardCtrl;

  late final Animation<double> _scrimOpacity;
  late final Animation<double> _cardScale;
  late final Animation<Offset> _cardSlide;

  @override
  void initState() {
    super.initState();

    _scrimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    )..forward();

    _cardCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..forward();

    _scrimOpacity = CurvedAnimation(
      parent: _scrimCtrl,
      curve: Curves.easeOut,
    );

    _cardScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.7, end: 1.04)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 65,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.04, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 35,
      ),
    ]).animate(_cardCtrl);

    _cardSlide = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).chain(CurveTween(curve: Curves.easeOut)).animate(_cardCtrl);
  }

  @override
  void dispose() {
    _scrimCtrl.dispose();
    _cardCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(gameControllerProvider(widget.args));
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final coinsEarned = state.mode == GameMode.daily
        ? EconomyConstants.coinsPerDailyPuzzle
        : EconomyConstants.coinsPerPracticePuzzle;

    return FadeTransition(
      opacity: _scrimOpacity,
      child: Container(
        color: Colors.black54,
        alignment: Alignment.center,
        child: SlideTransition(
          position: _cardSlide,
          child: ScaleTransition(
            scale: _cardScale,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Card(
                elevation: 8,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 32, 28, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // ── Trophy icon ───────────────────────────────────────
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: colors.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.emoji_events_rounded,
                          size: 40,
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ── Headline ──────────────────────────────────────────
                      Text(
                        'Correct!',
                        style: text.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // ── Answer reveal ─────────────────────────────────────
                      Text(
                        state.puzzle.answer,
                        style: text.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 3,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // ── Coin reward ───────────────────────────────────────
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 12),
                        decoration: BoxDecoration(
                          color: colors.secondaryContainer,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.monetization_on_rounded,
                              color: colors.secondary,
                              size: 22,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '+$coinsEarned coins',
                              style: text.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colors.onSecondaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // ── Streak hook (M3 will populate this) ───────────────
                      if (state.mode == GameMode.daily) ...[
                        const SizedBox(height: 12),
                        Text(
                          'Streak updated — M3',
                          style: text.bodySmall?.copyWith(
                            color: colors.outline,
                          ),
                        ),
                      ],

                      const SizedBox(height: 28),

                      // ── Continue button ───────────────────────────────────
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: widget.onContinue,
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            'Continue',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
