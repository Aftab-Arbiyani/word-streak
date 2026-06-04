import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/economy_constants.dart';
import '../../core/utils/decoy_algorithm.dart';
import '../../models/word_puzzle.dart';
import 'game_state.dart';

// ── Provider args ─────────────────────────────────────────────────────────────

/// Typed key for the .family provider.
/// Using a named record keeps call sites readable.
typedef GameArgs = ({WordPuzzle puzzle, GameMode mode});

// ── Provider ──────────────────────────────────────────────────────────────────

/// autoDispose: the controller (and its RNG seed) is discarded when the game
/// screen leaves the widget tree, so restarting always gives a fresh shuffle.
final gameControllerProvider = StateNotifierProvider.autoDispose
    .family<GameController, GameState, GameArgs>(
  (ref, args) => GameController(puzzle: args.puzzle, mode: args.mode),
);

// ── Controller ────────────────────────────────────────────────────────────────

/// Manages a single puzzle session.
///
/// Public surface:
///   [tapTile]             — player taps a keyboard tile
///   [tapSlot]             — player taps a filled slot to clear it
///   [revealLetter]        — hint: fill one random empty slot with the correct letter
///   [removeWrongLetters]  — hint: hide keyboard tiles not in the answer
///   [skipPuzzle]          — hint: mark as skipped
///
/// TODO M4: coin deduction must be verified BEFORE calling any hint method.
/// Add a `canAfford(int cost)` check in the caller and only invoke the hint
/// if the player has sufficient coins.
class GameController extends StateNotifier<GameState> {
  GameController._({required GameState initialState, required Random random})
      : _random = random,
        super(initialState);

  factory GameController({required WordPuzzle puzzle, required GameMode mode}) {
    final random = Random();
    return GameController._(
      initialState: _buildInitialState(puzzle, mode, random),
      random: random,
    );
  }

  final Random _random;

  // ── Public actions ────────────────────────────────────────────────────────

  /// Player taps tile at [tileIndex] in the keyboard.
  /// Fills the next empty slot in left-to-right order.
  void tapTile(int tileIndex) {
    if (state.isComplete) return;
    if (state.usedTileIndices.contains(tileIndex)) return;

    final nextEmpty = state.slots.indexWhere((s) => s == null);
    if (nextEmpty == -1) return; // all slots already filled

    final newSlots = List<String?>.from(state.slots)
      ..[nextEmpty] = state.tilePool[tileIndex];
    final newSlotToTile = List<int?>.from(state.slotToTileIndex)
      ..[nextEmpty] = tileIndex;
    final newUsed = {...state.usedTileIndices, tileIndex};

    final updated = state.copyWith(
      slots: newSlots,
      slotToTileIndex: newSlotToTile,
      usedTileIndices: newUsed,
    );

    state = _checkWin(updated) ? updated.copyWith(isWon: true) : updated;
  }

  /// Player taps filled slot at [slotIndex] to clear it.
  /// Returns the tile to the keyboard. No-ops on revealed (hint-locked) slots.
  void tapSlot(int slotIndex) {
    if (state.isComplete) return;
    if (state.slots[slotIndex] == null) return;
    if (state.revealedSlotIndices.contains(slotIndex)) return;

    final tileIndex = state.slotToTileIndex[slotIndex];
    final newSlots = List<String?>.from(state.slots)..[slotIndex] = null;
    final newSlotToTile = List<int?>.from(state.slotToTileIndex)
      ..[slotIndex] = null;
    final newUsed = Set<int>.from(state.usedTileIndices);
    if (tileIndex != null) newUsed.remove(tileIndex);

    state = state.copyWith(
      slots: newSlots,
      slotToTileIndex: newSlotToTile,
      usedTileIndices: newUsed,
    );
  }

  /// Hint: reveal a random unrevealed, unfilled slot with the correct letter.
  ///
  /// The revealed slot is locked — the player cannot clear it. The tile pool
  /// is unchanged (reveal does not consume a keyboard tile).
  ///
  /// TODO M4: caller must deduct [EconomyConstants.revealLetterCost] coins first.
  void revealLetter() {
    if (state.isComplete) return;

    // Candidates: unfilled slots that have not already been hint-revealed.
    final candidates = [
      for (int i = 0; i < state.slots.length; i++)
        if (state.slots[i] == null && !state.revealedSlotIndices.contains(i))
          i,
    ];
    if (candidates.isEmpty) return;

    final slotIndex = candidates[_random.nextInt(candidates.length)];
    final correctLetter = state.puzzle.answerLetters[slotIndex];

    final newSlots = List<String?>.from(state.slots)
      ..[slotIndex] = correctLetter;
    final newRevealed = {...state.revealedSlotIndices, slotIndex};

    // slotToTileIndex stays null for revealed slots (no tile consumed).
    final updated = state.copyWith(
      slots: newSlots,
      revealedSlotIndices: newRevealed,
    );

    state = _checkWin(updated) ? updated.copyWith(isWon: true) : updated;
  }

  /// Hint: hide keyboard tiles that are not part of the answer.
  ///
  /// Sets [GameState.wrongLettersRemoved]; the keyboard widget reads this flag
  /// to dim/hide decoy tiles. Does not change the tile pool itself.
  ///
  /// TODO M4: caller must deduct [EconomyConstants.removeWrongLettersCost] coins first.
  void removeWrongLetters() {
    if (state.isComplete) return;
    state = state.copyWith(wrongLettersRemoved: true);
  }

  /// Hint: skip the puzzle without marking it as solved.
  ///
  /// For [GameMode.daily]: counts as NOT completed → streak is not extended.
  /// For [GameMode.practice]: does not count toward pack-completion.
  ///
  /// TODO M4: caller must deduct [EconomyConstants.skipPuzzleCost] coins first.
  void skipPuzzle() {
    state = state.copyWith(isSkipped: true);
  }

  // ── Private helpers ───────────────────────────────────────────────────────

  static GameState _buildInitialState(
    WordPuzzle puzzle,
    GameMode mode,
    Random random,
  ) {
    final tilePool = DecoyAlgorithm.buildTilePool(
      answerLetters: puzzle.answerLetters,
      uniqueAnswerLetters: puzzle.uniqueAnswerLetters,
      decoyCount: EconomyConstants.keyboardDecoyCount,
      maxTiles: EconomyConstants.keyboardMaxTiles,
      random: random,
    );

    return GameState(
      puzzle: puzzle,
      mode: mode,
      tilePool: tilePool,
      slots: List<String?>.filled(puzzle.answerLetters.length, null),
      slotToTileIndex: List<int?>.filled(puzzle.answerLetters.length, null),
      usedTileIndices: const {},
      revealedSlotIndices: const {},
      wrongLettersRemoved: false,
      isWon: false,
      isSkipped: false,
    );
  }

  /// Win condition: every slot is filled AND the letters match the answer in order.
  static bool _checkWin(GameState s) {
    if (s.slots.any((slot) => slot == null)) return false;
    return listEquals(s.slots.whereType<String>().toList(), s.puzzle.answerLetters);
  }
}
