import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../game_controller.dart';
import '../game_state.dart';

/// Randomised letter-tile keyboard for the game screen.
///
/// ## Tile lifecycle
/// Each tile corresponds to one index in [GameState.tilePool].
///   - Available: full opacity, tappable.
///   - Used (in a slot): dimmed, not tappable.
///   - Decoy + wrongLettersRemoved hint active: hidden via zero opacity.
///
/// Tiles are never removed from the layout — only their opacity changes — so
/// the keyboard grid never reflows as the player places letters.
class LetterKeyboardWidget extends ConsumerWidget {
  const LetterKeyboardWidget({required this.args, super.key});

  final GameArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameControllerProvider(args));
    final controller = ref.read(gameControllerProvider(args).notifier);

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 7,
      runSpacing: 7,
      children: [
        for (int i = 0; i < state.tilePool.length; i++)
          _LetterTile(
            letter: state.tilePool[i],
            isUsed: state.usedTileIndices.contains(i),
            isHiddenDecoy: state.wrongLettersRemoved &&
                !state.puzzle.uniqueAnswerLetters.contains(state.tilePool[i]),
            isDisabled: state.isComplete,
            onTap: () => controller.tapTile(i),
          ),
      ],
    );
  }
}

// ── Individual letter tile ────────────────────────────────────────────────────

class _LetterTile extends StatefulWidget {
  const _LetterTile({
    required this.letter,
    required this.isUsed,
    required this.isHiddenDecoy,
    required this.isDisabled,
    required this.onTap,
  });

  final String letter;
  final bool isUsed;
  final bool isHiddenDecoy;
  final bool isDisabled;
  final VoidCallback onTap;

  @override
  State<_LetterTile> createState() => _LetterTileState();
}

class _LetterTileState extends State<_LetterTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressController;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 80),
      reverseDuration: const Duration(milliseconds: 120),
    );
    _scaleAnim = Tween<double>(begin: 1.0, end: 0.88)
        .chain(CurveTween(curve: Curves.easeInOut))
        .animate(_pressController);
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails _) {
    if (!widget.isUsed && !widget.isDisabled) {
      _pressController.forward();
    }
  }

  void _onTapUp(TapUpDetails _) => _pressController.reverse();
  void _onTapCancel() => _pressController.reverse();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tappable = !widget.isUsed && !widget.isDisabled && !widget.isHiddenDecoy;

    // Opacity: 0 when decoy is removed, 0.25 when used, 1.0 when available
    final targetOpacity = widget.isHiddenDecoy
        ? 0.0
        : widget.isUsed
            ? 0.22
            : 1.0;

    return AnimatedOpacity(
      opacity: targetOpacity,
      duration: const Duration(milliseconds: 250),
      child: ScaleTransition(
        scale: _scaleAnim,
        child: GestureDetector(
          onTapDown: _onTapDown,
          onTapUp: _onTapUp,
          onTapCancel: _onTapCancel,
          onTap: tappable ? widget.onTap : null,
          child: Container(
            width: 46,
            height: 50,
            decoration: BoxDecoration(
              color: tappable
                  ? colors.secondaryContainer
                  : colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: tappable ? colors.secondary : colors.outlineVariant,
                width: 1.5,
              ),
              boxShadow: tappable
                  ? [
                      BoxShadow(
                        color: colors.shadow.withOpacity(0.08),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      )
                    ]
                  : null,
            ),
            alignment: Alignment.center,
            child: Text(
              widget.letter,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: tappable
                    ? colors.onSecondaryContainer
                    : colors.onSurface.withOpacity(0.3),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
