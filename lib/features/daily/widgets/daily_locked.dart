import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/streak_constants.dart';
import '../../../core/services/streak_service.dart';
import '../../../core/storage/storage_service.dart';

/// Shown on the Daily screen when today's puzzle has already been completed.
///
/// Displays:
///   - Completion checkmark + motivational message.
///   - Current streak (prominent).
///   - Live countdown to the next daily puzzle (updates every second).
///   - "Buy Streak Freeze" button if the player doesn't own one.
class DailyLockedWidget extends ConsumerStatefulWidget {
  const DailyLockedWidget({required this.streakState, super.key});

  final StreakState streakState;

  @override
  ConsumerState<DailyLockedWidget> createState() => _DailyLockedWidgetState();
}

class _DailyLockedWidgetState extends ConsumerState<DailyLockedWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entryCtrl;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;
  Timer? _countdownTimer;
  Duration _untilMidnight = _calcUntilMidnight();

  @override
  void initState() {
    super.initState();

    _entryCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500))
      ..forward();

    _fadeAnim =
        CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut);

    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).chain(CurveTween(curve: Curves.easeOut)).animate(_entryCtrl);

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _untilMidnight = _calcUntilMidnight());
    });
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }

  static Duration _calcUntilMidnight() {
    final now = DateTime.now();
    final tomorrow =
        DateTime(now.year, now.month, now.day).add(const Duration(days: 1));
    return tomorrow.difference(now);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final streak = widget.streakState.currentStreak;
    final hasFreeze = widget.streakState.streakFreezeAvailable;
    final coins = ref.watch(
        storageServiceProvider.select((s) => s.coinBalance));
    final canAffordFreeze = coins >= StreakConstants.streakFreezeCost;

    final h = _untilMidnight.inHours.toString().padLeft(2, '0');
    final m = (_untilMidnight.inMinutes % 60).toString().padLeft(2, '0');
    final s = (_untilMidnight.inSeconds % 60).toString().padLeft(2, '0');

    return FadeTransition(
      opacity: _fadeAnim,
      child: SlideTransition(
        position: _slideAnim,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── Completion check ────────────────────────────────────────
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.check_circle_rounded,
                      size: 44, color: colors.primary),
                ),
                const SizedBox(height: 16),
                Text(
                  'Great job today!',
                  style: text.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  'Come back tomorrow for the next puzzle.',
                  style: text.bodyMedium
                      ?.copyWith(color: colors.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 32),

                // ── Streak display ──────────────────────────────────────────
                _StreakCard(streak: streak),

                const SizedBox(height: 24),

                // ── Countdown ───────────────────────────────────────────────
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 18),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: colors.outlineVariant),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.timer_outlined,
                              size: 16, color: colors.onSurfaceVariant),
                          const SizedBox(width: 6),
                          Text(
                            'Next puzzle in',
                            style: text.labelMedium?.copyWith(
                                color: colors.onSurfaceVariant),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$h:$m:$s',
                        style: text.displaySmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 3,
                          color: colors.primary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // ── Streak Freeze button ────────────────────────────────────
                if (!hasFreeze)
                  _StreakFreezeButton(
                    canAfford: canAffordFreeze,
                    coins: coins,
                  )
                else
                  _FreezeActiveChip(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Streak card ───────────────────────────────────────────────────────────────

class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.streak});

  final int streak;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.primaryContainer,
            colors.primary.withOpacity(0.12),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: colors.primary.withOpacity(0.25), width: 1.5),
      ),
      child: Row(
        children: [
          Icon(Icons.local_fire_department_rounded,
              size: 40, color: colors.primary),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$streak',
                style: text.displayMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: colors.primary,
                  height: 1,
                ),
              ),
              Text(
                streak == 1 ? 'day streak' : 'day streak',
                style: text.titleMedium?.copyWith(
                  color: colors.onPrimaryContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const Spacer(),
          // Next milestone hint
          _NextMilestoneChip(streak: streak),
        ],
      ),
    );
  }
}

class _NextMilestoneChip extends StatelessWidget {
  const _NextMilestoneChip({required this.streak});

  final int streak;

  @override
  Widget build(BuildContext context) {
    final milestones =
        StreakConstants.milestoneRewards.keys.toList()..sort();
    final next = milestones.where((m) => m > streak).firstOrNull;
    if (next == null) return const SizedBox.shrink();

    final left = next - streak;
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        Text(
          '$left',
          style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: colors.tertiary),
        ),
        Text(
          'to milestone',
          style: Theme.of(context)
              .textTheme
              .labelSmall
              ?.copyWith(color: colors.tertiary),
        ),
      ],
    );
  }
}

// ── Streak freeze button ──────────────────────────────────────────────────────

class _StreakFreezeButton extends ConsumerWidget {
  const _StreakFreezeButton(
      {required this.canAfford, required this.coins});

  final bool canAfford;
  final int coins;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final cost = StreakConstants.streakFreezeCost;

    return OutlinedButton(
      onPressed: canAfford
          ? () => ref
              .read(streakNotifierProvider.notifier)
              .purchaseStreakFreeze()
          : null,
      style: OutlinedButton.styleFrom(
        padding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        side: BorderSide(
            color: canAfford ? colors.primary : colors.outlineVariant),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.ac_unit_rounded,
              size: 18,
              color: canAfford ? colors.primary : colors.outline),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Buy Streak Freeze',
                style: text.labelLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: canAfford ? colors.primary : colors.outline,
                ),
              ),
              Text(
                canAfford
                    ? 'Protects your streak for 1 missed day · $cost coins'
                    : 'Need $cost coins (have $coins)',
                style: text.labelSmall?.copyWith(
                    color: canAfford
                        ? colors.onSurfaceVariant
                        : colors.error),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FreezeActiveChip extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: colors.primaryContainer.withOpacity(0.6),
        borderRadius: BorderRadius.circular(12),
        border:
            Border.all(color: colors.primary.withOpacity(0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.ac_unit_rounded,
              size: 16, color: colors.primary),
          const SizedBox(width: 6),
          Text(
            'Streak Freeze active',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
