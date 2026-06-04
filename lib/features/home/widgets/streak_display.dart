import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/streak_service.dart';

/// Prominent streak display for the Home screen.
///
/// Shows the current streak with a flame icon. When the streak is 0, renders
/// a softer "Start your streak!" prompt. Used in M4's Home screen.
///
/// Can also be used in compact form (just the flame + number chip) by passing
/// [compact: true].
class StreakDisplay extends ConsumerWidget {
  const StreakDisplay({this.compact = false, super.key});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final streakState = ref.watch(streakNotifierProvider);

    if (!streakState.isLoaded) {
      return const SizedBox(height: 56);
    }

    return compact
        ? _CompactStreak(streak: streakState.currentStreak)
        : _FullStreak(
            streak: streakState.currentStreak,
            hasFreeze: streakState.streakFreezeAvailable,
          );
  }
}

// ── Full display (Home screen hero) ──────────────────────────────────────────

class _FullStreak extends StatelessWidget {
  const _FullStreak({required this.streak, required this.hasFreeze});

  final int streak;
  final bool hasFreeze;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    if (streak == 0) {
      return Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Row(
          children: [
            Icon(Icons.local_fire_department_outlined,
                size: 32, color: colors.onSurfaceVariant),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Start your streak!',
                      style: text.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  Text('Complete today\'s daily puzzle.',
                      style: text.bodySmall
                          ?.copyWith(color: colors.onSurfaceVariant)),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.primaryContainer,
            colors.primary.withOpacity(0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: colors.primary.withOpacity(0.3), width: 1.5),
      ),
      child: Row(
        children: [
          Icon(Icons.local_fire_department_rounded,
              size: 38, color: colors.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    style: text.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: colors.primary,
                    ),
                    children: [
                      TextSpan(text: '$streak'),
                      TextSpan(
                        text: streak == 1 ? ' day' : ' days',
                        style: text.titleMedium?.copyWith(
                            color: colors.onPrimaryContainer,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                Text(
                  'current streak',
                  style: text.labelMedium?.copyWith(
                      color: colors.onPrimaryContainer),
                ),
              ],
            ),
          ),
          if (hasFreeze)
            Tooltip(
              message: 'Streak Freeze active',
              child: Icon(Icons.ac_unit_rounded,
                  size: 22, color: colors.primary),
            ),
        ],
      ),
    );
  }
}

// ── Compact display (AppBar chip) ─────────────────────────────────────────────

class _CompactStreak extends StatelessWidget {
  const _CompactStreak({required this.streak});

  final int streak;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: streak > 0
            ? colors.primaryContainer
            : colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.local_fire_department_rounded,
            size: 16,
            color: streak > 0 ? colors.primary : colors.onSurfaceVariant,
          ),
          const SizedBox(width: 4),
          Text(
            '$streak',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: streak > 0
                      ? colors.onPrimaryContainer
                      : colors.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}
