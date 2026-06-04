import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/economy_constants.dart';
import '../../core/services/ads/ad_service.dart';
import '../../core/services/daily_selector_service.dart';
import '../../core/services/economy_service.dart';
import '../../core/services/level_loader_service.dart';
import '../../core/services/streak_service.dart';
import '../../core/storage/storage_service.dart';
import '../../features/category/level_select_screen.dart';
import '../../features/daily/daily_screen.dart';
import '../../features/settings/settings_screen.dart';
import 'widgets/cross_promo_card.dart';
import 'widgets/streak_display.dart';

// ── Category display metadata ─────────────────────────────────────────────────

const Map<String, String> _categoryEmoji = {
  'animals': '🦁',
  'food': '🍕',
  'nature': '🌿',
  'objects': '📦',
  'verbs': '⚡',
  'places': '🗺️',
  'science': '🔬',
};

String _displayName(String slug) =>
    slug[0].toUpperCase() + slug.substring(1);

// ── Home screen ───────────────────────────────────────────────────────────────

/// App home screen — the daily-challenge hub and practice category grid.
///
/// Sections (top to bottom):
///   1. Daily Challenge card — streak + "Play Today" / "Completed" state.
///   2. Practice grid — auto-discovered category tiles.
///   3. Earn Coins row — "Watch Ad" button (M5 wires the actual ad).
///   4. More Games — cross-promo card.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coins = ref.watch(coinNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Word Streak'),
        centerTitle: false,
        actions: [
          // Coin balance chip
          _CoinChip(balance: coins),
          const SizedBox(width: 8),
          // Settings
          IconButton(
            icon: const Icon(Icons.settings_rounded),
            tooltip: 'Settings',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          // ── Daily Challenge card ────────────────────────────────────────
          const _DailyChallengeCard(),
          const SizedBox(height: 28),

          // ── Practice section ────────────────────────────────────────────
          Text(
            'Practice',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          const _CategoryGrid(),
          const SizedBox(height: 24),

          // ── Earn coins ──────────────────────────────────────────────────
          const _EarnCoinsButton(),
          const SizedBox(height: 16),

          // ── Cross-promo ─────────────────────────────────────────────────
          const CrossPromoCard(mode: CrossPromoCardMode.full),
        ],
      ),
    );
  }
}

// ── Daily challenge card ──────────────────────────────────────────────────────

class _DailyChallengeCard extends ConsumerStatefulWidget {
  const _DailyChallengeCard();

  @override
  ConsumerState<_DailyChallengeCard> createState() =>
      _DailyChallengeCardState();
}

class _DailyChallengeCardState extends ConsumerState<_DailyChallengeCard> {
  Timer? _timer;
  Duration _untilMidnight = _calc();

  static Duration _calc() {
    final now = DateTime.now();
    final tomorrow =
        DateTime(now.year, now.month, now.day).add(const Duration(days: 1));
    return tomorrow.difference(now);
  }

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) {
        if (mounted) setState(() => _untilMidnight = _calc());
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final streakState = ref.watch(streakNotifierProvider);
    final dailyAsync = ref.watch(dailyPuzzleProvider);
    final isCompleted = streakState.isCompletedToday;
    final streak = streakState.currentStreak;

    final h = _untilMidnight.inHours.toString().padLeft(2, '0');
    final m = (_untilMidnight.inMinutes % 60).toString().padLeft(2, '0');
    final s = (_untilMidnight.inSeconds % 60).toString().padLeft(2, '0');

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isCompleted
              ? [
                  colors.surfaceContainerLow,
                  colors.surfaceContainerLow,
                ]
              : [
                  colors.primaryContainer,
                  colors.primary.withOpacity(0.08),
                ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isCompleted
              ? colors.outlineVariant
              : colors.primary.withOpacity(0.3),
          width: 1.5,
        ),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Row(
            children: [
              Icon(
                isCompleted
                    ? Icons.check_circle_rounded
                    : Icons.today_rounded,
                color: isCompleted ? colors.primary : colors.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Daily Challenge',
                style: text.labelLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.primary,
                ),
              ),
              const Spacer(),
              // Streak chip
              if (streak > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: colors.primary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.local_fire_department_rounded,
                          size: 14, color: colors.primary),
                      const SizedBox(width: 3),
                      Text(
                        '$streak',
                        style: text.labelMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: colors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),

          if (!isCompleted) ...[
            // Puzzle hint
            dailyAsync.when(
              data: (puzzle) => Text(
                puzzle != null
                    ? 'Category: ${puzzle.category} · ${puzzle.difficulty.label}'
                    : 'Ready to play',
                style: text.bodySmall
                    ?.copyWith(color: colors.onSurfaceVariant),
              ),
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 14),
            // Play button
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const DailyScreen()),
                ),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text(
                  'Play Today\'s Puzzle',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ] else ...[
            // Completed state
            Row(
              children: [
                Icon(Icons.star_rounded,
                    size: 18, color: colors.primary),
                const SizedBox(width: 6),
                Text('Completed today!',
                    style: text.titleSmall?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 10),
            // Countdown
            Row(
              children: [
                Icon(Icons.timer_outlined,
                    size: 14, color: colors.onSurfaceVariant),
                const SizedBox(width: 4),
                Text(
                  'Next puzzle in  $h:$m:$s',
                  style: text.bodyMedium?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const DailyScreen()),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('View My Streak'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Category grid ─────────────────────────────────────────────────────────────

class _CategoryGrid extends ConsumerWidget {
  const _CategoryGrid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slugsAsync = ref.watch(categorySlugsProvider);
    final completedIds = ref.watch(
        storageServiceProvider.select((s) => s.completedLevelIds));
    final allPuzzlesAsync = ref.watch(allPuzzlesProvider);

    return slugsAsync.when(
      loading: () => const Center(
          child: Padding(
        padding: EdgeInsets.all(24),
        child: CircularProgressIndicator(),
      )),
      error: (e, _) => Text('Error loading categories: $e'),
      data: (slugs) {
        if (slugs.isEmpty) {
          return const Text('No categories found.');
        }
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.55,
          ),
          itemCount: slugs.length,
          itemBuilder: (context, i) {
            final slug = slugs[i];
            final allPuzzles = allPuzzlesAsync.valueOrNull ?? [];
            final categoryPuzzles =
                allPuzzles.where((p) => p.category.toLowerCase() == slug).toList();
            final completedInCat = categoryPuzzles
                .where((p) => completedIds.contains(p.id))
                .length;

            return _CategoryTile(
              slug: slug,
              total: categoryPuzzles.length,
              completed: completedInCat,
            );
          },
        );
      },
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.slug,
    required this.total,
    required this.completed,
  });

  final String slug;
  final int total;
  final int completed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final emoji = _categoryEmoji[slug] ?? '📚';
    final name = _displayName(slug);
    final pct = total == 0 ? 0.0 : completed / total;

    return Material(
      color: colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => LevelSelectScreen(
                categorySlug: slug, displayName: name),
          ),
        ),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(emoji, style: const TextStyle(fontSize: 26)),
                  const Spacer(),
                  if (completed > 0)
                    Text(
                      '$completed/$total',
                      style: text.labelSmall?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.bold),
                    ),
                ],
              ),
              const Spacer(),
              Text(
                name,
                style: text.titleSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: pct,
                  minHeight: 4,
                  backgroundColor:
                      colors.surfaceContainerHighest,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Earn coins button ─────────────────────────────────────────────────────────

/// "Watch Ad → Get Free Coins" row.
///
/// Enabled only when the device is online AND a rewarded ad is loaded.
/// Shows a "loading" state while the ad is being fetched after app start.
class _EarnCoinsButton extends ConsumerWidget {
  const _EarnCoinsButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final adService = ref.watch(adServiceProvider);
    final colors = Theme.of(context).colorScheme;
    final adReady = adService.isRewardedAdReady;

    return OutlinedButton(
      onPressed: () => _onTap(context, ref),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        side: BorderSide(
            color: adReady ? colors.secondary : colors.outlineVariant),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            adReady
                ? Icons.play_circle_rounded
                : Icons.hourglass_empty_rounded,
            color: adReady ? colors.secondary : colors.outline,
            size: 22,
          ),
          const SizedBox(width: 10),
          Text(
            adReady
                ? 'Watch Ad → Get ${EconomyConstants.coinsPerRewardedAd} Free Coins'
                : 'Ad loading…',
            style: TextStyle(
              color: adReady ? colors.secondary : colors.outline,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _onTap(BuildContext context, WidgetRef ref) async {
    // Connectivity check first.
    final result = await Connectivity().checkConnectivity();
    final online =
        !result.contains(ConnectivityResult.none) && result.isNotEmpty;

    if (!context.mounted) return;

    if (!online) {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('No connection'),
          content:
              const Text('Internet connection required to watch ads.'),
          actions: [
            FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK')),
          ],
        ),
      );
      return;
    }

    final adService = ref.read(adServiceProvider);
    if (!adService.isRewardedAdReady) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ad is still loading. Please try again shortly.'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    await adService.showRewardedAd(
      onRewarded: (coins) async {
        await ref.read(coinNotifierProvider.notifier).earn(coins);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('+$coins coins earned!'),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      },
    );
  }
}

// ── Coin chip ─────────────────────────────────────────────────────────────────

class _CoinChip extends StatelessWidget {
  const _CoinChip({required this.balance});

  final int balance;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.monetization_on_rounded,
              size: 16, color: colors.secondary),
          const SizedBox(width: 4),
          Text(
            '$balance',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.onSecondaryContainer,
                ),
          ),
        ],
      ),
    );
  }
}
