import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/economy_constants.dart';
import '../../core/services/ads/ad_service.dart';
import '../../core/services/economy_service.dart';
import '../../core/storage/storage_service.dart';
import '../../models/word_puzzle.dart';
import 'game_controller.dart';
import 'game_state.dart';
import 'widgets/answer_slots.dart';
import 'widgets/clue_display.dart';
import 'widgets/hint_bar.dart';
import 'widgets/letter_keyboard.dart';
import 'widgets/win_overlay.dart';

/// Practice game screen.
///
/// Used for [GameMode.practice] only — the daily puzzle goes through
/// [DailyScreen] which uses its own layout and [StreakCelebrationOverlay].
///
/// ## Economy (M4)
/// When [GameState.isWon] transitions to true:
///   - Awards [EconomyConstants.coinsPerPracticePuzzle] coins.
///   - Marks the puzzle ID as completed in [StorageService].
///   - Increments the interstitial counter; M5 will show the ad when the
///     counter reaches [EconomyConstants.interstitialAfterEveryN].
///
/// ## Win flow
/// [WinOverlay] slides in when [state.isWon] is true. Its "Continue" button
/// pops this screen. The Level Select screen will refresh completed state
/// from storage on rebuild.
class GameScreen extends ConsumerWidget {
  const GameScreen({
    required this.puzzle,
    required this.mode,
    super.key,
  });

  final WordPuzzle puzzle;
  final GameMode mode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final args = (puzzle: puzzle, mode: mode);
    final state = ref.watch(gameControllerProvider(args));
    final coins = ref.watch(coinNotifierProvider);

    // Practice economy: fire once when isWon transitions to true.
    ref.listen<GameState>(
      gameControllerProvider(args),
      (prev, next) {
        if ((prev?.isWon ?? false) == false && next.isWon &&
            mode == GameMode.practice) {
          _onPracticeWin(ref, puzzle.id);
        }
      },
    );

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          puzzle.category,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        actions: [
          _CoinChip(balance: coins),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClueDisplay(puzzle: puzzle),
                  const SizedBox(height: 24),
                  _ProgressBar(args: args),
                  const SizedBox(height: 20),
                  Center(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: AnswerSlotsWidget(args: args),
                    ),
                  ),
                  const SizedBox(height: 20),
                  HintBar(args: args),
                  const SizedBox(height: 20),
                  if (state.isSkipped)
                    _SkippedBanner(puzzle: puzzle)
                  else
                    Expanded(
                      child:
                          Center(child: LetterKeyboardWidget(args: args)),
                    ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
          if (state.isWon)
            WinOverlay(
              args: args,
              onContinue: () =>
                  _handleContinue(context, ref, mode),
            ),
        ],
      ),
    );
  }

  /// Awards practice coins, marks level completed, increments interstitial counter.
  /// The interstitial is shown in [_handleContinue] when the player taps Continue.
  static Future<void> _onPracticeWin(WidgetRef ref, int puzzleId) async {
    await ref
        .read(coinNotifierProvider.notifier)
        .earn(EconomyConstants.coinsPerPracticePuzzle);

    final storage = ref.read(storageServiceProvider);
    await storage.addCompletedLevelId(puzzleId);
    await incrementPracticeCount(storage);
  }

  /// Handles the WinOverlay "Continue" tap.
  ///
  /// For practice mode: checks if an interstitial is due, shows it between
  /// screens if so, then pops. Navigation always proceeds — the ad is skipped
  /// gracefully if unavailable or if the player is offline.
  ///
  /// Daily mode never reaches this path (DailyScreen handles its own overlay).
  static Future<void> _handleContinue(
    BuildContext context,
    WidgetRef ref,
    GameMode mode,
  ) async {
    if (mode == GameMode.practice) {
      final storage = ref.read(storageServiceProvider);
      final showAd = await checkAndResetInterstitialIfDue(storage);

      if (showAd) {
        final adService = ref.read(adServiceProvider);
        if (adService.isInterstitialAdReady) {
          // Show ad; navigation fires from onDismissed callback.
          await adService.showInterstitialAd(
            onDismissed: () {
              if (context.mounted) Navigator.of(context).pop();
            },
          );
          return;
        }
      }
    }
    if (context.mounted) Navigator.of(context).pop();
  }
}

// ── Progress bar ──────────────────────────────────────────────────────────────

class _ProgressBar extends ConsumerWidget {
  const _ProgressBar({required this.args});

  final GameArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(gameControllerProvider(args));
    final progress =
        state.totalSlots == 0 ? 0.0 : state.filledCount / state.totalSlots;
    final colors = Theme.of(context).colorScheme;

    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: colors.surfaceContainerHigh,
              valueColor: AlwaysStoppedAnimation(
                state.isWon ? colors.primary : colors.secondary,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          '${state.filledCount}/${state.totalSlots}',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}

// ── Skipped banner ────────────────────────────────────────────────────────────

class _SkippedBanner extends StatelessWidget {
  const _SkippedBanner({required this.puzzle});

  final WordPuzzle puzzle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Expanded(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.skip_next_rounded,
                size: 48, color: colors.outline),
            const SizedBox(height: 12),
            Text('Puzzle skipped',
                style: text.titleMedium
                    ?.copyWith(color: colors.onSurfaceVariant)),
            const SizedBox(height: 6),
            Text(
              'The answer was:  ${puzzle.answer}',
              style: text.bodyMedium?.copyWith(
                color: colors.onSurface,
                fontWeight: FontWeight.w600,
                letterSpacing: 2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Coin chip ─────────────────────────────────────────────────────────────────

class _CoinChip extends StatelessWidget {
  const _CoinChip({required this.balance});

  final int balance;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.monetization_on_rounded,
              size: 16, color: colors.secondary),
          const SizedBox(width: 4),
          Text(
            '$balance',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.onSecondaryContainer,
                ),
          ),
        ],
      ),
    );
  }
}
