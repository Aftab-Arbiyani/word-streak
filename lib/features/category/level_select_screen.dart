import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/level_loader_service.dart';
import '../../core/storage/storage_service.dart';
import '../../features/game/game_screen.dart';
import '../../features/game/game_state.dart';
import '../../models/difficulty.dart';
import '../../models/word_puzzle.dart';

/// Grid of levels for a single category.
///
/// All levels are unlocked in the MVP — no progression gate. Completed
/// levels show a check; the rest show their level number + difficulty colour.
///
/// Navigates to [GameScreen] in [GameMode.practice] when a tile is tapped.
class LevelSelectScreen extends ConsumerWidget {
  const LevelSelectScreen({
    required this.categorySlug,
    required this.displayName,
    super.key,
  });

  final String categorySlug;
  final String displayName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final puzzlesAsync =
        ref.watch(categoryPuzzlesProvider(categorySlug));
    final completedIds =
        ref.watch(storageServiceProvider.select((s) => s.completedLevelIds));

    return Scaffold(
      appBar: AppBar(
        title: Text(displayName),
        centerTitle: false,
      ),
      body: puzzlesAsync.when(
        loading: () =>
            const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Could not load levels.\n$e',
                textAlign: TextAlign.center),
          ),
        ),
        data: (puzzles) {
          if (puzzles.isEmpty) {
            return const Center(
              child: Text('No levels in this category yet.'),
            );
          }

          // Sort by ID so the grid order matches content order.
          final sorted = [...puzzles]..sort((a, b) => a.id.compareTo(b.id));

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ProgressHeader(
                  total: sorted.length,
                  completed: completedIds
                      .where((id) =>
                          sorted.any((p) => p.id == id))
                      .length),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: sorted.length,
                  itemBuilder: (context, index) {
                    final puzzle = sorted[index];
                    final isCompleted =
                        completedIds.contains(puzzle.id);
                    return _LevelTile(
                      number: index + 1,
                      puzzle: puzzle,
                      isCompleted: isCompleted,
                      onTap: () => _openLevel(context, puzzle),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openLevel(BuildContext context, WordPuzzle puzzle) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            GameScreen(puzzle: puzzle, mode: GameMode.practice),
      ),
    );
  }
}

// ── Progress header ───────────────────────────────────────────────────────────

class _ProgressHeader extends StatelessWidget {
  const _ProgressHeader(
      {required this.total, required this.completed});

  final int total;
  final int completed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final pct = total == 0 ? 0.0 : completed / total;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '$completed / $total levels',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
              ),
              const Spacer(),
              Text(
                '${(pct * 100).round()}%',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 6,
              backgroundColor: colors.surfaceContainerHigh,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Level tile ────────────────────────────────────────────────────────────────

class _LevelTile extends StatelessWidget {
  const _LevelTile({
    required this.number,
    required this.puzzle,
    required this.isCompleted,
    required this.onTap,
  });

  final int number;
  final WordPuzzle puzzle;
  final bool isCompleted;
  final VoidCallback onTap;

  static Color _difficultyColor(Difficulty d, ColorScheme colors) =>
      switch (d) {
        Difficulty.easy => colors.primaryContainer,
        Difficulty.medium => colors.tertiaryContainer,
        Difficulty.hard => colors.errorContainer,
      };

  static Color _difficultyFg(Difficulty d, ColorScheme colors) =>
      switch (d) {
        Difficulty.easy => colors.onPrimaryContainer,
        Difficulty.medium => colors.onTertiaryContainer,
        Difficulty.hard => colors.onErrorContainer,
      };

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final bg = isCompleted
        ? colors.primary
        : _difficultyColor(puzzle.difficulty, colors);
    final fg = isCompleted
        ? colors.onPrimary
        : _difficultyFg(puzzle.difficulty, colors);

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isCompleted)
                Icon(Icons.check_circle_rounded, color: fg, size: 26)
              else
                Text(
                  '$number',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: fg,
                  ),
                ),
              const SizedBox(height: 4),
              Text(
                puzzle.difficulty.label,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: fg.withOpacity(0.75),
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
