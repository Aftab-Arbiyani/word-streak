import 'dart:math';

/// Builds the keyboard tile pool for a Word Streak puzzle.
///
/// ## Algorithm
/// 1. Start with **all** answer letter instances, including duplicates for
///    repeated characters. E.g. "BALLOON" → [B, A, L, L, O, O, N] (7 tiles).
///    This ensures the player always has exactly the right tiles to spell the
///    answer.
/// 2. Pick up to [decoyCount] decoy letters drawn randomly from A–Z excluding
///    letters already in [uniqueAnswerLetters].
/// 3. Apply the [maxTiles] cap. The cap only trims decoys — answer letters are
///    never removed. If the answer alone has more unique letters than [maxTiles],
///    the cap is silently overridden to fit all answer tiles.
/// 4. Shuffle the final pool.
///
/// ## Tile identity
/// Each tile is an independent instance in the returned list. Duplicate letters
/// (e.g. the two L tiles in BALLOON) occupy separate indices so the game
/// controller can track which specific tile was placed in which slot.
abstract final class DecoyAlgorithm {
  /// Returns a shuffled list of letter strings representing the keyboard tiles.
  ///
  /// [answerLetters]       — every letter occurrence in the answer (spaces stripped).
  /// [uniqueAnswerLetters] — the set of unique answer letters, used to exclude
  ///                         them from the decoy candidate pool.
  /// [decoyCount]          — number of wrong letters to add (from EconomyConstants).
  /// [maxTiles]            — maximum total tiles (from EconomyConstants).
  /// [random]              — caller-supplied RNG so the algorithm is testable.
  static List<String> buildTilePool({
    required List<String> answerLetters,
    required Set<String> uniqueAnswerLetters,
    required int decoyCount,
    required int maxTiles,
    required Random random,
  }) {
    // Answer part — preserves duplicates (e.g. BALLOON → L appears twice)
    final answerPart = List<String>.from(answerLetters);

    // Decoy candidates: A–Z minus all unique answer letters
    final candidates = List.generate(26, (i) => String.fromCharCode(65 + i))
        .where((c) => !uniqueAnswerLetters.contains(c))
        .toList()
      ..shuffle(random);

    // How many decoys can fit within the effective cap?
    // The cap must never drop below answerPart.length so the puzzle stays solvable.
    final effectiveCap = max(answerPart.length, maxTiles);
    final decoysToAdd = max(0, min(decoyCount, effectiveCap - answerPart.length));

    final pool = [
      ...answerPart,
      ...candidates.take(min(decoysToAdd, candidates.length)),
    ];

    pool.shuffle(random);
    return pool;
  }
}
