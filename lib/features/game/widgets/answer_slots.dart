import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game_controller.dart';
import '../game_state.dart';

/// Renders the answer slot grid.
///
/// ## Layout
/// Multi-word answers render as separate groups with a visible gap between
/// words. Each group is a [Row] of [_SlotTile] widgets. Groups are wrapped in
/// a [Wrap] so long answers reflow naturally on small screens.
///
/// Example — "POLAR BEAR":
///   [P][O][L][A][R]  ·  [B][E][A][R]
///
/// ## Slot interactions
/// - Empty slot: shows an outlined box with an underscore guide.
/// - Filled slot: shows the letter; tapping clears it and returns the tile.
/// - Revealed slot: shows the letter with a distinct highlight; cannot be cleared.
/// - Won state: all slots pulse to a success colour with a brief animation.
class AnswerSlotsWidget extends ConsumerWidget {
  const AnswerSlotsWidget({required this.args, super.key});

  final GameArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameControllerProvider(args));
    final controller = ref.read(gameControllerProvider(args).notifier);

    // Build word groups with slot offset tracking
    final groups = <Widget>[];
    int slotOffset = 0;

    for (int wordIdx = 0; wordIdx < state.puzzle.words.length; wordIdx++) {
      final word = state.puzzle.words[wordIdx];
      final wordTiles = <Widget>[];

      for (int letterIdx = 0; letterIdx < word.length; letterIdx++) {
        final slotIndex = slotOffset + letterIdx;
        wordTiles.add(
          _SlotTile(
            letter: state.slots[slotIndex],
            isRevealed: state.revealedSlotIndices.contains(slotIndex),
            isWon: state.isWon,
            onTap: () => controller.tapSlot(slotIndex),
          ),
        );
        if (letterIdx < word.length - 1) {
          wordTiles.add(const SizedBox(width: 4));
        }
      }

      groups.add(Row(mainAxisSize: MainAxisSize.min, children: wordTiles));

      // Visible word-break gap between words (not after the last word)
      if (wordIdx < state.puzzle.words.length - 1) {
        groups.add(const _WordGap());
      }

      slotOffset += word.length;
    }

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      runSpacing: 10,
      children: groups,
    );
  }
}

// ── Word-gap marker ───────────────────────────────────────────────────────────

/// Thin vertical bar shown between word groups.
class _WordGap extends StatelessWidget {
  const _WordGap();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Container(
        width: 2,
        height: 32,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.outlineVariant,
          borderRadius: BorderRadius.circular(1),
        ),
      ),
    );
  }
}

// ── Individual slot tile ──────────────────────────────────────────────────────

class _SlotTile extends StatefulWidget {
  const _SlotTile({
    required this.letter,
    required this.isRevealed,
    required this.isWon,
    required this.onTap,
  });

  final String? letter;
  final bool isRevealed;
  final bool isWon;
  final VoidCallback onTap;

  @override
  State<_SlotTile> createState() => _SlotTileState();
}

class _SlotTileState extends State<_SlotTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _popController;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _popController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
    );
    _scaleAnim = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.18)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.18, end: 1.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 50,
      ),
    ]).animate(_popController);
  }

  @override
  void didUpdateWidget(_SlotTile old) {
    super.didUpdateWidget(old);
    // Pop animation triggers whenever a letter is placed in this slot.
    if (old.letter == null && widget.letter != null) {
      _popController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _popController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isEmpty = widget.letter == null;

    // Colour scheme per slot state
    final (bg, fg, border) = switch ((isEmpty, widget.isRevealed, widget.isWon)) {
      (true, _, _) => (
          colors.surfaceContainerLowest,
          colors.onSurface,
          colors.outline,
        ),
      // Hint-revealed slot — distinct container colour
      (false, true, false) => (
          colors.tertiaryContainer,
          colors.onTertiaryContainer,
          colors.tertiary,
        ),
      // Won state — success green via primaryContainer
      (false, _, true) => (
          colors.primaryContainer,
          colors.onPrimaryContainer,
          colors.primary,
        ),
      // Normal filled
      (false, false, false) => (
          colors.secondaryContainer,
          colors.onSecondaryContainer,
          colors.secondary,
        ),
    };

    return ScaleTransition(
      scale: _scaleAnim,
      child: GestureDetector(
        onTap: isEmpty ? null : widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          width: 38,
          height: 44,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: border, width: isEmpty ? 1.5 : 2),
          ),
          alignment: Alignment.center,
          child: isEmpty
              ? Container(
                  width: 18,
                  height: 2,
                  decoration: BoxDecoration(
                    color: colors.outlineVariant,
                    borderRadius: BorderRadius.circular(1),
                  ),
                )
              : Text(
                  widget.letter!,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: fg,
                    letterSpacing: 0,
                  ),
                ),
        ),
      ),
    );
  }
}
