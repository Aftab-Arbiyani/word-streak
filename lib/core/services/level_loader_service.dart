import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/word_puzzle.dart';

/// Discovers and loads practice puzzle data from JSON files in `assets/levels/`.
///
/// ## Category auto-discovery
/// Uses Flutter's [AssetManifest] (available since Flutter 3.7) to list all
/// `.json` files under `assets/levels/` at runtime. Adding a new category
/// requires only:
///   1. Dropping a `.json` file in `assets/levels/`.
///   2. Running `flutter pub get` to refresh the asset manifest.
///   No code changes required.
///
/// ## Error handling
/// Files that are missing, malformed, or contain invalid puzzle entries are
/// *skipped with a debug log* — they never crash the app. Gameplay continues
/// with whatever puzzles loaded successfully from the remaining files.
class LevelLoaderService {
  const LevelLoaderService();

  /// Loads all practice puzzles from all discovered category JSON files.
  Future<List<WordPuzzle>> loadAllPuzzles() async {
    final files = await _discoverLevelFiles();
    final puzzles = <WordPuzzle>[];

    for (final path in files) {
      try {
        puzzles.addAll(await _loadFile(path));
      } catch (e, st) {
        debugPrint('[LevelLoader] Skipped $path: $e\n$st');
      }
    }

    _assertNoDuplicateIds(puzzles);
    return puzzles;
  }

  /// Loads puzzles for a single category slug (filename without extension).
  ///
  /// Example: `loadCategory('animals')` loads `assets/levels/animals.json`.
  Future<List<WordPuzzle>> loadCategory(String slug) async {
    return _loadFile('assets/levels/$slug.json');
  }

  /// Returns sorted category slugs for all discovered level files.
  ///
  /// Each slug is the filename without `.json` and maps to a display category.
  /// The Category screen uses this list to build its grid.
  Future<List<String>> discoverCategories() async {
    final files = await _discoverLevelFiles();
    return files
        .map((path) => path.split('/').last.replaceAll('.json', ''))
        .toList()
      ..sort();
  }

  // ── Private helpers ───────────────────────────────────────────────────────

  Future<List<String>> _discoverLevelFiles() async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    return manifest
        .listAssets()
        .where(
          (key) =>
              key.startsWith('assets/levels/') && key.endsWith('.json'),
        )
        .toList()
      ..sort();
  }

  Future<List<WordPuzzle>> _loadFile(String assetPath) async {
    final raw = await rootBundle.loadString(assetPath);
    final decoded = json.decode(raw);

    if (decoded is! List) {
      throw FormatException('$assetPath: expected a JSON array at root');
    }

    final puzzles = <WordPuzzle>[];
    for (final item in decoded) {
      if (item is! Map<String, dynamic>) {
        debugPrint('[LevelLoader] Skipped non-object entry in $assetPath');
        continue;
      }
      try {
        puzzles.add(WordPuzzle.fromJson(item));
      } catch (e) {
        debugPrint('[LevelLoader] Skipped bad entry in $assetPath: $e');
      }
    }
    return puzzles;
  }

  void _assertNoDuplicateIds(List<WordPuzzle> puzzles) {
    final seen = <int>{};
    for (final p in puzzles) {
      if (!seen.add(p.id)) {
        debugPrint(
          '[LevelLoader] WARNING: duplicate puzzle id=${p.id} '
          '(answer: ${p.answer}). Each id must be globally unique.',
        );
      }
    }
  }
}

// ── Riverpod providers ────────────────────────────────────────────────────────

final levelLoaderServiceProvider = Provider<LevelLoaderService>((ref) {
  return const LevelLoaderService();
});

/// All practice puzzles from all category files, loaded once and cached.
final allPuzzlesProvider = FutureProvider<List<WordPuzzle>>((ref) {
  return ref.read(levelLoaderServiceProvider).loadAllPuzzles();
});

/// Sorted list of category slugs discovered from asset files.
final categorySlugsProvider = FutureProvider<List<String>>((ref) {
  return ref.read(levelLoaderServiceProvider).discoverCategories();
});

/// Puzzles for a single category slug.
final categoryPuzzlesProvider =
    FutureProvider.family<List<WordPuzzle>, String>((ref, slug) {
  return ref.read(levelLoaderServiceProvider).loadCategory(slug);
});
