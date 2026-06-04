import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/services/analytics_service.dart';
import '../../../core/services/cross_promo/cross_promo_service.dart';
import '../../../models/sibling_app.dart';

// ── Mode ──────────────────────────────────────────────────────────────────────

/// Controls the visual weight of the card.
enum CrossPromoCardMode {
  /// Full "More Games" card: icon + title + tagline + CTA button.
  /// Used on the Home screen and the Settings "More Games" row.
  full,

  /// Compact banner: small icon + title + subtle "Play now →" link.
  /// Used as a fallback when an AdMob ad fails to load.
  compact,
}

// ── Public widget ─────────────────────────────────────────────────────────────

/// Cross-promotion card for sibling studio apps.
///
/// - Watches [promoAppsProvider]; renders [SizedBox.shrink] when the list is
///   empty (app already installed or config missing).
/// - If multiple siblings exist in the future, shows only the first. Extend
///   with a ListView or PageView when needed.
/// - Tapping fires [AnalyticsService.logCrossPromoClick] then opens
///   [SiblingApp.storeUrl] via url_launcher.
/// - If offline or the URL fails to launch, shows a "no connection" dialog
///   and continues normally.
class CrossPromoCard extends ConsumerWidget {
  const CrossPromoCard({
    super.key,
    this.mode = CrossPromoCardMode.full,
  });

  final CrossPromoCardMode mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appsAsync = ref.watch(promoAppsProvider);

    return appsAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (apps) {
        if (apps.isEmpty) return const SizedBox.shrink();
        final app = apps.first;
        return mode == CrossPromoCardMode.full
            ? _FullCard(app: app)
            : _CompactCard(app: app);
      },
    );
  }
}

// ── Full card ─────────────────────────────────────────────────────────────────

class _FullCard extends ConsumerWidget {
  const _FullCard({required this.app});

  final SiblingApp app;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            _AppIcon(assetPath: app.iconAsset, size: 56),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    app.title,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    app.tagline,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(
              onPressed: () => _handleTap(context, ref, app, 'home'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(72, 36),
              ),
              child: const Text('Try it'),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Compact card ──────────────────────────────────────────────────────────────

class _CompactCard extends ConsumerWidget {
  const _CompactCard({required this.app});

  final SiblingApp app;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () => _handleTap(context, ref, app, 'ad_fallback'),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          border: Border.all(color: colors.outlineVariant),
          borderRadius: BorderRadius.circular(8),
          color: colors.surfaceContainerLowest,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            _AppIcon(assetPath: app.iconAsset, size: 28),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                app.title,
                style: Theme.of(context).textTheme.bodyMedium,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              'Play now →',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Tap handler (shared) ──────────────────────────────────────────────────────

Future<void> _handleTap(
  BuildContext context,
  WidgetRef ref,
  SiblingApp app,
  String placement,
) async {
  ref.read(analyticsServiceProvider).logCrossPromoClick(
        siblingAppId: app.id,
        placement: placement,
      );

  final connectivity = await Connectivity().checkConnectivity();
  final isOnline = !connectivity.contains(ConnectivityResult.none) &&
      connectivity.isNotEmpty;

  if (!isOnline) {
    if (context.mounted) _showNoInternetDialog(context);
    return;
  }

  final uri = Uri.parse(app.storeUrl);
  try {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) _showNoInternetDialog(context);
  } catch (_) {
    if (context.mounted) _showNoInternetDialog(context);
  }
}

// ── No-internet dialog ────────────────────────────────────────────────────────

void _showNoInternetDialog(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('No connection'),
      content: const Text(
        'Internet connection required to watch ads.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

// ── App icon with letter fallback ─────────────────────────────────────────────

class _AppIcon extends StatelessWidget {
  const _AppIcon({required this.assetPath, required this.size});

  final String assetPath;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.22),
      child: Image.asset(
        assetPath,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            width: size,
            height: size,
            color: Theme.of(context).colorScheme.primaryContainer,
            alignment: Alignment.center,
            child: Text(
              assetPath.isNotEmpty ? assetPath[0].toUpperCase() : '?',
              style: TextStyle(
                fontSize: size * 0.5,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onPrimaryContainer,
              ),
            ),
          );
        },
      ),
    );
  }
}
