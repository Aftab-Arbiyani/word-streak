/// Puzzle difficulty levels, ordered from easiest to hardest.
enum Difficulty {
  easy,
  medium,
  hard;

  /// Parses a string from JSON. Unrecognised values default to [easy] so a
  /// single malformed entry doesn't reject an entire level file.
  static Difficulty fromString(String value) {
    return Difficulty.values.firstWhere(
      (d) => d.name == value.toLowerCase().trim(),
      orElse: () => easy,
    );
  }

  String get label {
    switch (this) {
      case easy:
        return 'Easy';
      case medium:
        return 'Medium';
      case hard:
        return 'Hard';
    }
  }
}
