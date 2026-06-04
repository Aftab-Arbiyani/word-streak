import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:connectivity_plus/connectivity_plus.dart';

import '../../../core/constants/economy_constants.dart';
import '../../../core/services/ads/ad_service.dart';
import '../../../core/services/economy_service.dart';
import '../game_controller.dart';
import '../game_state.dart';

/// Row of three hint buttons shown below the answer slots.
///
/// ## Coin flow (M4)
///   1. Player taps a hint button.
///   2. [CoinNotifier] checks balance vs cost.
///   3. If insufficient → [showInsufficientCoinsDialog].
///   4. If sufficient → coins deducted, then the hint is applied.
///
/// ## "Watch Ad" path (M5)
///   The insufficient-coins dialog exposes an `offerAd` parameter that M5
///   will set true when a rewarded ad is loaded and the cooldown has elapsed
///   ([EconomyConstants.rewardedAdHintCooldown]).
class HintBar extends ConsumerWidget {
  const HintBar({required this.args, super.key});

  final GameArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameControllerProvider(args));
    final coins = ref.watch(coinNotifierProvider);

    final canReveal = !state.isComplete &&
        state.slots.asMap().entries.any(
              (e) =>
                  e.value == null &&
                  !state.revealedSlotIndices.contains(e.key),
            );

    return Row(
      children: [
        _HintButton(
          icon: Icons.visibility_rounded,
          label: 'Reveal',
          cost: EconomyConstants.revealLetterCost,
          enabled: canReveal,
          canAfford: coins >= EconomyConstants.revealLetterCost,
          onTap: () => _onHint(
            context,
            ref,
            cost: EconomyConstants.revealLetterCost,
            coins: coins,
            apply: () => ref
                .read(gameControllerProvider(args).notifier)
                .revealLetter(),
          ),
        ),
        const SizedBox(width: 8),
        _HintButton(
          icon: Icons.backspace_rounded,
          label: 'Remove',
          cost: EconomyConstants.removeWrongLettersCost,
          enabled: !state.isComplete && !state.wrongLettersRemoved,
          canAfford: coins >= EconomyConstants.removeWrongLettersCost,
          onTap: () => _onHint(
            context,
            ref,
            cost: EconomyConstants.removeWrongLettersCost,
            coins: coins,
            apply: () => ref
                .read(gameControllerProvider(args).notifier)
                .removeWrongLetters(),
          ),
        ),
        const SizedBox(width: 8),
        _HintButton(
          icon: Icons.skip_next_rounded,
          label: 'Skip',
          cost: EconomyConstants.skipPuzzleCost,
          enabled: !state.isComplete,
          canAfford: coins >= EconomyConstants.skipPuzzleCost,
          isDestructive: true,
          onTap: () => _onHint(
            context,
            ref,
            cost: EconomyConstants.skipPuzzleCost,
            coins: coins,
            apply: () => ref
                .read(gameControllerProvider(args).notifier)
                .skipPuzzle(),
          ),
        ),
      ],
    );
  }

  /// Checks balance, deducts coins, then applies the hint.
  /// If balance is insufficient, offers a "Watch Ad" path when an ad is ready.
  static Future<void> _onHint(
    BuildContext context,
    WidgetRef ref, {
    required int cost,
    required int coins,
    required VoidCallback apply,
  }) async {
    if (coins < cost) {
      // Offer the Watch Ad path if a rewarded ad is loaded and device is online.
      final adService = ref.read(adServiceProvider);
      final connectivity = await Connectivity().checkConnectivity();
      final online =
          !connectivity.contains(ConnectivityResult.none) &&
              connectivity.isNotEmpty;
      final offerAd = adService.isRewardedAdReady && online;

      if (!context.mounted) return;

      showInsufficientCoinsDialog(
        context,
        cost: cost,
        balance: coins,
        offerAd: offerAd,
        onWatchAd: offerAd
            ? () async {
                final earned = await adService.showRewardedAd(
                  onRewarded: (c) =>
                      ref.read(coinNotifierProvider.notifier).earn(c),
                );
                // After earning, auto-apply the hint if now affordable.
                if (earned &&
                    ref.read(coinNotifierProvider) >= cost &&
                    context.mounted) {
                  final ok =
                      await ref.read(coinNotifierProvider.notifier).spend(cost);
                  if (ok) apply();
                }
              }
            : null,
      );
      return;
    }

    final ok = await ref.read(coinNotifierProvider.notifier).spend(cost);
    if (!ok) {
      if (context.mounted) {
        showInsufficientCoinsDialog(context, cost: cost, balance: coins);
      }
      return;
    }

    apply();
  }
}

// ── Individual hint button ────────────────────────────────────────────────────

class _HintButton extends StatelessWidget {
  const _HintButton({
    required this.icon,
    required this.label,
    required this.cost,
    required this.enabled,
    required this.canAfford,
    required this.onTap,
    this.isDestructive = false,
  });

  final IconData icon;
  final String label;
  final int cost;
  final bool enabled;
  final bool canAfford;
  final VoidCallback onTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final activeColor = isDestructive ? colors.error : colors.primary;
    final activeBg = isDestructive
        ? colors.errorContainer
        : colors.primaryContainer;

    // Dim when enabled but cannot afford — visually distinct from fully disabled.
    final effectiveEnabled = enabled;
    final dimmed = enabled && !canAfford;

    return Expanded(
      child: Opacity(
        opacity: dimmed ? 0.55 : 1.0,
        child: Material(
          color: effectiveEnabled ? activeBg : colors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: effectiveEnabled ? onTap : null,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: effectiveEnabled
                        ? activeColor
                        : colors.onSurface.withOpacity(0.3),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: text.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: effectiveEnabled
                          ? activeColor
                          : colors.onSurface.withOpacity(0.3),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.monetization_on_rounded,
                        size: 11,
                        color: effectiveEnabled
                            ? activeColor.withOpacity(0.7)
                            : colors.onSurface.withOpacity(0.2),
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '$cost',
                        style: text.labelSmall?.copyWith(
                          fontSize: 10,
                          color: effectiveEnabled
                              ? activeColor.withOpacity(0.7)
                              : colors.onSurface.withOpacity(0.2),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
