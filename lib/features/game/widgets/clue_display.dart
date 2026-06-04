import 'package:flutter/material.dart';

import '../../../models/word_puzzle.dart';

/// Displays the puzzle clue and a difficulty badge.
///
/// Kept as a pure presentation widget — takes the [puzzle] directly so it can
/// be reused in preview/debug contexts without a full provider tree.
class ClueDisplay extends StatelessWidget {
  const ClueDisplay({required this.puzzle, super.key});

  final WordPuzzle puzzle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Card(
      elevation: 0,
      color: colors.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Category + difficulty row
            Row(
              children: [
                Icon(Icons.category_rounded, size: 14, color: colors.onSurfaceVariant),
                const SizedBox(width: 4),
                Text(
                  puzzle.category,
                  style: text.labelSmall?.copyWith(color: colors.onSurfaceVariant),
                ),
                const Spacer(),
                _DifficultyBadge(difficulty: puzzle.difficulty.label),
              ],
            ),
            const SizedBox(height: 12),
            // Clue text
            Text(
              puzzle.clue,
              style: text.bodyLarge?.copyWith(
                height: 1.45,
                color: colors.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DifficultyBadge extends StatelessWidget {
  const _DifficultyBadge({required this.difficulty});

  final String difficulty;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (bg, fg) = switch (difficulty) {
      'Easy'   => (colors.primaryContainer, colors.onPrimaryContainer),
      'Medium' => (colors.tertiaryContainer, colors.onTertiaryContainer),
      'Hard'   => (colors.errorContainer, colors.onErrorContainer),
      _        => (colors.surfaceContainerHighest, colors.onSurface),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        difficulty,
        style: Theme.of(context)
            .textTheme
            .labelSmall
            ?.copyWith(color: fg, fontWeight: FontWeight.w600),
      ),
    );
  }
}
