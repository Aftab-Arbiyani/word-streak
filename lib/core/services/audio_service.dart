import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Audio service interface.
///
/// The app runs silently when [NullAudioService] is active — no errors, no
/// crashes. To enable real audio, implement this interface using the
/// `audioplayers` package (already in pubspec.yaml) and swap the provider.
///
/// ── Required audio asset files ───────────────────────────────────────────────
/// Place these under assets/audio/ and uncomment the assets entry in pubspec.yaml:
///
///   correct_answer.mp3     — played when the player fills the last letter slot
///   wrong_letter.mp3       — played when a selected letter doesn't fit
///   coin_earn.mp3          — played on coin reward (ad or level complete)
///   level_complete.mp3     — played on practice level completion
///   streak_extended.mp3    — distinct celebratory sound for streak extension
///                            (should feel more special than level_complete)
///   button_tap.mp3         — generic UI tap feedback
///   background_music.mp3   — looped ambient music (optional, long file)
///
/// ─────────────────────────────────────────────────────────────────────────────
abstract class AudioService {
  Future<void> playCorrectAnswer();
  Future<void> playWrongLetter();
  Future<void> playCoinEarn();
  Future<void> playLevelComplete();

  /// Played when the daily puzzle is solved and the streak increases.
  /// Should be more celebratory than [playLevelComplete] — this is the
  /// emotional high point of the daily retention loop.
  Future<void> playStreakExtended();

  Future<void> playButtonTap();

  /// Enables or disables sound effects. Persisted to storage by the caller.
  Future<void> setSoundEnabled(bool enabled);

  /// Enables or disables background music. Persisted to storage by the caller.
  Future<void> setMusicEnabled(bool enabled);

  Future<void> dispose();
}

/// Silent implementation — safe default when audio assets are not yet present.
class NullAudioService implements AudioService {
  const NullAudioService();

  @override Future<void> playCorrectAnswer() async {}
  @override Future<void> playWrongLetter() async {}
  @override Future<void> playCoinEarn() async {}
  @override Future<void> playLevelComplete() async {}
  @override Future<void> playStreakExtended() async {}
  @override Future<void> playButtonTap() async {}
  @override Future<void> setSoundEnabled(bool enabled) async {}
  @override Future<void> setMusicEnabled(bool enabled) async {}
  @override Future<void> dispose() async {}
}

final audioServiceProvider = Provider<AudioService>((ref) {
  return const NullAudioService();
  // Replace with your real implementation:
  // final service = AudioPlayersService();
  // ref.onDispose(service.dispose);
  // return service;
});
