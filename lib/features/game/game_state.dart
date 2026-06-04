import 'package:flutter/foundation.dart';

import '../../models/word_puzzle.dart';

/// Which mode the game screen is running in.
///
/// Affects:
///   - Whether solving the puzzle extends the streak ([daily]).
///   - Whether it contributes to the interstitial-ad counter ([practice]).
///   - Whether skipping counts as "not completed" for streak purposes
///     (skipping [daily] does NOT extend the streak).
enum GameMode { daily, practice }

/// Immutable snapshot of a single puzzle session's state.
///
/// ## Slot model
/// [slots] has one entry per *letter* in the answer (spaces are stripped).
/// A null value means the slot is empty; a non-null String means it holds
/// that letter.
///
/// ## Tile pool model
/// [tilePool] is the full shuffled keyboard. Tiles are individual instances —
/// if the answer has two L's, the pool contains two separate 'L' entries at
/// different indices. This lets the controller track exactly which tile fills
/// which slot.
///
/// [usedTileIndices] is the set of tile-pool indices currently placed in a slot.
/// [slotToTileIndex] maps each slot → the tile index that filled it (null if
/// the slot is empty or was filled by the reveal-letter hint).
///
/// ## Hint state
/// [revealedSlotIndices] marks slots locked by the "Reveal Letter" hint.
/// These slots cannot be cleared by the player.
/// [wrongLettersRemoved] is set by the "Remove Wrong Letters" hint; the
/// keyboard widget reads it to hide decoy tiles visually.
@immutable
class GameState {
  const GameState({
    required this.puzzle,
    required this.mode,
    required this.tilePool,
    required this.slots,
    required this.slotToTileIndex,
    required this.usedTileIndices,
    required this.revealedSlotIndices,
    required this.wrongLettersRemoved,
    required this.isWon,
    required this.isSkipped,
  });

  final WordPuzzle puzzle;
  final GameMode mode;

  /// Full keyboard tile pool (shuffled). May contain duplicate letters.
  final List<String> tilePool;

  /// One entry per answer letter (spaces stripped). null = empty.
  final List<String?> slots;

  /// slot index → tile pool index. null for empty slots or hint-revealed slots.
  final List<int?> slotToTileIndex;

  /// Tile pool indices currently placed in a slot.
  final Set<int> usedTileIndices;

  /// Slot indices filled and locked by the "Reveal Letter" hint.
  final Set<int> revealedSlotIndices;

  /// True after the "Remove Wrong Letters" hint fires.
  /// The keyboard widget hides tiles not in puzzle.uniqueAnswerLetters.
  final bool wrongLettersRemoved;

  final bool isWon;
  final bool isSkipped;

  // ── Derived ────────────────────────────────────────────────────────────────

  bool get isComplete => isWon || isSkipped;
  int get filledCount => slots.where((s) => s != null).length;
  int get totalSlots => slots.length;

  GameState copyWith({
    WordPuzzle? puzzle,
    GameMode? mode,
    List<String>? tilePool,
    List<String?>? slots,
    List<int?>? slotToTileIndex,
    Set<int>? usedTileIndices,
    Set<int>? revealedSlotIndices,
    bool? wrongLettersRemoved,
    bool? isWon,
    bool? isSkipped,
  }) {
    return GameState(
      puzzle: puzzle ?? this.puzzle,
      mode: mode ?? this.mode,
      tilePool: tilePool ?? this.tilePool,
      slots: slots ?? this.slots,
      slotToTileIndex: slotToTileIndex ?? this.slotToTileIndex,
      usedTileIndices: usedTileIndices ?? this.usedTileIndices,
      revealedSlotIndices: revealedSlotIndices ?? this.revealedSlotIndices,
      wrongLettersRemoved: wrongLettersRemoved ?? this.wrongLettersRemoved,
      isWon: isWon ?? this.isWon,
      isSkipped: isSkipped ?? this.isSkipped,
    );
  }
}
