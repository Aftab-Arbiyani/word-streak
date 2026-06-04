import 'difficulty.dart';

/// A single Word Streak puzzle — a text clue paired with a hidden answer.
///
/// ## Answer normalisation rules
/// - Stored and compared in UPPERCASE.
/// - Leading/trailing whitespace is stripped on load.
/// - Internal spaces are preserved so multi-word answers render with word
///   breaks in the slot grid (e.g. "POLAR BEAR" = 2 words, 9 letter-slots).
/// - Only A–Z and space are allowed in [answer]. Numbers, hyphens, and
///   accented characters are not supported by the MVP slot renderer.
/// - Comparison ignores spaces: the player types only letters; the engine
///   auto-advances past space positions in the slot grid.
///
/// ## JSON schema
/// ```json
/// {
///   "id":         1,
///   "category":   "Animals",
///   "clue":       "A flightless seabird with black and white feathers that swims expertly in cold ocean waters",
///   "answer":     "PENGUIN",
///   "difficulty": "easy"
/// }
/// ```
///
/// ## Daily pool
/// Daily puzzles live in `assets/daily/daily.json` and use the same schema.
/// IDs in the 9001–9500 range are reserved for the daily pool (see
/// CONTENT_GUIDELINES.md). The [WordPuzzle] model does not carry a
/// `dailyEligible` flag because daily vs practice is determined by which
/// file the puzzle lives in, not a field on the object.
class WordPuzzle {
  final int id;
  final String category;

  /// Original descriptive clue as it appears in JSON.
  /// Never copied verbatim from a copyrighted dictionary — see CONTENT_GUIDELINES.md.
  final String clue;

  /// Normalised answer: uppercase, trimmed. Spaces preserved for multi-word answers.
  final String answer;

  final Difficulty difficulty;

  const WordPuzzle({
    required this.id,
    required this.category,
    required this.clue,
    required this.answer,
    required this.difficulty,
  });

  factory WordPuzzle.fromJson(Map<String, dynamic> json) {
    final rawAnswer = json['answer'] as String;
    final normalised = rawAnswer.toUpperCase().trim();
    _validateAnswer(normalised, json);

    return WordPuzzle(
      id: json['id'] as int,
      category: (json['category'] as String).trim(),
      clue: (json['clue'] as String).trim(),
      answer: normalised,
      difficulty: Difficulty.fromString(json['difficulty'] as String),
    );
  }

  /// All letters in the answer, spaces excluded.
  /// Used to build the keyboard tile pool.
  /// Example: "POLAR BEAR" → ['P','O','L','A','R','B','E','A','R']
  List<String> get answerLetters =>
      answer.split('').where((c) => c != ' ').toList();

  /// Unique letters in the answer (no spaces).
  /// Used for decoy generation — decoys are drawn from A–Z minus this set.
  Set<String> get uniqueAnswerLetters => answerLetters.toSet();

  /// Words in the answer, used to render word-break gaps in the slot grid.
  /// Example: "POLAR BEAR" → ['POLAR', 'BEAR']
  List<String> get words => answer.split(' ');

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'clue': clue,
        'answer': answer,
        'difficulty': difficulty.name,
      };

  static void _validateAnswer(String answer, Map<String, dynamic> source) {
    // Only A–Z and space. Loud failure during development so bad content is
    // caught early; in production this is guarded by fromJson try/catch in
    // the loader.
    final invalid = answer.split('').where((c) => c != ' ' && !_isLetter(c));
    if (invalid.isNotEmpty) {
      throw FormatException(
        'WordPuzzle id=${source['id']}: answer "$answer" contains invalid '
        'characters: ${invalid.join()}. Only A–Z and spaces are allowed.',
      );
    }
    if (answer.replaceAll(' ', '').isEmpty) {
      throw FormatException(
        'WordPuzzle id=${source['id']}: answer "$answer" contains no letters.',
      );
    }
  }

  static bool _isLetter(String c) =>
      c.codeUnitAt(0) >= 65 && c.codeUnitAt(0) <= 90;

  @override
  String toString() => 'WordPuzzle(id: $id, answer: $answer)';

  @override
  bool operator ==(Object other) => other is WordPuzzle && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
