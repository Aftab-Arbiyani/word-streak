import 'package:flutter/material.dart';

import '../../../features/home/widgets/cross_promo_card.dart';

/// Slot-filling widget shown in place of a banner ad when AdMob fails to load.
///
/// ── Milestone 5 wiring note ──────────────────────────────────────────────────
/// When the real AdBannerWidget is built in M5, replace this stub with:
///
///   adWidget.onAdFailedToLoad = (_) {
///     // swap ad container child for AdFallbackBanner()
///   };
///
/// The compact CrossPromoCard is sized to ~50dp height to match a standard
/// AdMob banner slot so the layout doesn't reflow on swap.
/// ─────────────────────────────────────────────────────────────────────────────
class AdFallbackBanner extends StatelessWidget {
  const AdFallbackBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return const CrossPromoCard(mode: CrossPromoCardMode.compact);
  }
}
