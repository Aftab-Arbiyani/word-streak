import 'package:flutter/material.dart';

import '../../../core/services/streak_service.dart';
import '../../../core/constants/streak_constants.dart';

/// Full-screen celebration overlay shown when the daily puzzle is solved.
///
/// This is intentionally more theatrical than the practice [WinOverlay] —
/// extending a streak is the emotional high-point of the daily retention loop.
///
/// ## Animation sequence
///   1. Dark scrim fades in (250 ms).
///   2. Content card slides up + scales in with a slight elastic overshoot (450 ms).
///   3. Streak flame icon bounces in with an independent elastic animation.
///   4. If a milestone was reached, a badge pulses in with a 200 ms delay.
///
/// [onContinue] is called when the player taps "Continue". Navigation and
/// locked-state transition are handled by the caller ([DailyScreen]).
class StreakCelebrationOverlay extends StatefulWidget {
  const StreakCelebrationOverlay({
    required this.result,
    required this.onContinue,
    super.key,
  });

  final DailySolveResult result;
  final VoidCallback onContinue;

  @override
  State<StreakCelebrationOverlay> createState() =>
      _StreakCelebrationOverlayState();
}

class _StreakCelebrationOverlayState extends State<StreakCelebrationOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _scrimCtrl;
  late final AnimationController _cardCtrl;
  late final AnimationController _flameCtrl;
  late final AnimationController _milestoneCtrl;

  late final Animation<double> _scrimOpacity;
  late final Animation<double> _cardScale;
  late final Animation<Offset> _cardSlide;
  late final Animation<double> _flameScale;
  late final Animation<double> _milestoneScale;

  @override
  void initState() {
    super.initState();

    _scrimCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 250))
      ..forward();

    _cardCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 450))
      ..forward();

    _flameCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500))
      ..forward();

    _milestoneCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 350));
    if (widget.result.hitMilestone) {
      Future.delayed(const Duration(milliseconds: 250),
          () => _milestoneCtrl.forward());
    }

    _scrimOpacity =
        CurvedAnimation(parent: _scrimCtrl, curve: Curves.easeOut);

    _cardScale = TweenSequence<double>([
      TweenSequenceItem(
          tween: Tween(begin: 0.65, end: 1.05)
              .chain(CurveTween(curve: Curves.easeOut)),
          weight: 70),
      TweenSequenceItem(
          tween: Tween(begin: 1.05, end: 1.0)
              .chain(CurveTween(curve: Curves.easeInOut)),
          weight: 30),
    ]).animate(_cardCtrl);

    _cardSlide = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).chain(CurveTween(curve: Curves.easeOut)).animate(_cardCtrl);

    _flameScale = TweenSequence<double>([
      TweenSequenceItem(
          tween: Tween(begin: 0.0, end: 1.2)
              .chain(CurveTween(curve: Curves.elasticOut)),
          weight: 80),
      TweenSequenceItem(
          tween: Tween(begin: 1.2, end: 1.0)
              .chain(CurveTween(curve: Curves.easeIn)),
          weight: 20),
    ]).animate(_flameCtrl);

    _milestoneScale = TweenSequence<double>([
      TweenSequenceItem(
          tween: Tween(begin: 0.0, end: 1.15)
              .chain(CurveTween(curve: Curves.easeOut)),
          weight: 70),
      TweenSequenceItem(
          tween: Tween(begin: 1.15, end: 1.0)
              .chain(CurveTween(curve: Curves.easeIn)),
          weight: 30),
    ]).animate(_milestoneCtrl);
  }

  @override
  void dispose() {
    _scrimCtrl.dispose();
    _cardCtrl.dispose();
    _flameCtrl.dispose();
    _milestoneCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final result = widget.result;

    return FadeTransition(
      opacity: _scrimOpacity,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              colors.primary.withOpacity(0.85),
              Colors.black.withOpacity(0.72),
            ],
          ),
        ),
        child: Center(
          child: SlideTransition(
            position: _cardSlide,
            child: ScaleTransition(
              scale: _cardScale,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Card(
                  elevation: 12,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28)),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(28, 36, 28, 28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // ── Flame icon ──────────────────────────────────────
                        ScaleTransition(
                          scale: _flameScale,
                          child: Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              color: colors.primaryContainer,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: colors.primary.withOpacity(0.35),
                                  blurRadius: 20,
                                  spreadRadius: 4,
                                ),
                              ],
                            ),
                            child: Icon(Icons.local_fire_department_rounded,
                                size: 46, color: colors.primary),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // ── Streak number ───────────────────────────────────
                        Text(
                          '${result.newStreak}',
                          style: text.displayLarge?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: colors.primary,
                            height: 1,
                          ),
                        ),
                        Text(
                          result.newStreak == 1 ? 'day streak!' : 'day streak!',
                          style: text.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          result.newStreak > result.previousStreak
                              ? 'Keep it going!'
                              : 'You did it!',
                          style: text.bodyMedium
                              ?.copyWith(color: colors.onSurfaceVariant),
                        ),

                        // ── Milestone badge ─────────────────────────────────
                        if (result.hitMilestone) ...[
                          const SizedBox(height: 16),
                          ScaleTransition(
                            scale: _milestoneScale,
                            child: _MilestoneBadge(
                              streakDay: result.milestoneDay,
                              bonusCoins: result.coinsFromMilestone,
                            ),
                          ),
                        ],

                        const SizedBox(height: 20),

                        // ── Coin reward ─────────────────────────────────────
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 12),
                          decoration: BoxDecoration(
                            color: colors.secondaryContainer,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.monetization_on_rounded,
                                  color: colors.secondary, size: 22),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '+${result.coinsFromDaily} daily reward',
                                    style: text.labelMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: colors.onSecondaryContainer,
                                    ),
                                  ),
                                  if (result.hitMilestone)
                                    Text(
                                      '+${result.coinsFromMilestone} milestone bonus',
                                      style: text.labelSmall?.copyWith(
                                        color: colors.secondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(width: 12),
                              Text(
                                '+${result.totalCoins}',
                                style: text.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w900,
                                  color: colors.onSecondaryContainer,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // ── Next milestone hint ─────────────────────────────
                        if (!result.hitMilestone) ...[
                          const SizedBox(height: 8),
                          _NextMilestoneHint(currentStreak: result.newStreak),
                        ],

                        const SizedBox(height: 28),

                        // ── Continue button ─────────────────────────────────
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: widget.onContinue,
                            style: FilledButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 15),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16)),
                            ),
                            child: const Text(
                              'Awesome!',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700),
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
      ),
    );
  }
}

// ── Milestone badge ───────────────────────────────────────────────────────────

class _MilestoneBadge extends StatelessWidget {
  const _MilestoneBadge(
      {required this.streakDay, required this.bonusCoins});

  final int streakDay;
  final int bonusCoins;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            colors.tertiary.withOpacity(0.2),
            colors.primary.withOpacity(0.15),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.tertiary, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, color: colors.tertiary, size: 22),
          const SizedBox(width: 8),
          Text(
            '$streakDay-Day Milestone  +$bonusCoins coins',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.tertiary,
                ),
          ),
        ],
      ),
    );
  }
}

// ── Next milestone hint ───────────────────────────────────────────────────────

class _NextMilestoneHint extends StatelessWidget {
  const _NextMilestoneHint({required this.currentStreak});

  final int currentStreak;

  @override
  Widget build(BuildContext context) {
    // Find the next milestone above currentStreak
    final milestones = StreakConstants.milestoneRewards.keys.toList()..sort();
    final next = milestones.where((m) => m > currentStreak).firstOrNull;
    if (next == null) return const SizedBox.shrink();

    final daysLeft = next - currentStreak;
    return Text(
      '$daysLeft more day${daysLeft == 1 ? '' : 's'} until the $next-day milestone!',
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
      textAlign: TextAlign.center,
    );
  }
}
