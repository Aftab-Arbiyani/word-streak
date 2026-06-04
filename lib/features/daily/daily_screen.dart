import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/daily_selector_service.dart';
import '../../core/services/streak_service.dart';
import '../../features/game/game_controller.dart';
import '../../features/game/game_state.dart';
import '../../features/game/widgets/answer_slots.dart';
import '../../features/game/widgets/clue_display.dart';
import '../../features/game/widgets/hint_bar.dart';
import '../../features/game/widgets/letter_keyboard.dart';
import '../../models/word_puzzle.dart';
import 'widgets/daily_locked.dart';
import 'widgets/streak_celebration.dart';

/// The daily challenge screen.
///
/// ## Screen states
///   Loading  — waiting for today's puzzle to resolve.
///   Playing  — game in progress (uses shared game widgets).
///   Won      — streak celebration overlay shown; transitions to locked.
///   Locked   — puzzle completed today; shows streak + countdown.
///
/// ## Streak integration
/// When [GameState.isWon] transitions to true, [StreakNotifier.onDailySolved]
/// is called, coins are awarded, and [StreakCelebrationOverlay] is shown.
/// The freeze check ([StreakNotifier.checkOnOpen]) runs on first open via
/// [initState].
class DailyScreen extends ConsumerStatefulWidget {
  const DailyScreen({super.key});

  @override
  ConsumerState<DailyScreen> createState() => _DailyScreenState();
}

class _DailyScreenState extends ConsumerState<DailyScreen> {
  /// Holds the result of the most recent daily solve so the celebration
  /// overlay knows what coins / streak to display. Cleared when the overlay
  /// is dismissed, which triggers the rebuild to show the locked state.
  DailySolveResult? _solveResult;

  @override
  void initState() {
    super.initState();
    // Check for missed days and consume freeze if applicable.
    // Runs on first frame so the provider tree is ready.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(streakNotifierProvider.notifier).checkOnOpen();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final streakState = ref.watch(streakNotifierProvider);
    final dailyAsync = ref.watch(dailyPuzzleProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Daily Challenge'),
        actions: [
          _StreakChip(streak: streakState.currentStreak),
          const SizedBox(width: 12),
        ],
      ),
      body: dailyAsync.when(
        loading: () =>
            const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Could not load today\'s puzzle.\n$e',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (puzzle) {
          if (puzzle == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Daily pool is empty.\nAdd entries to assets/daily/daily.json.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          // Already completed today (and celebration has been dismissed)
          if (streakState.isCompletedToday && _solveResult == null) {
            return DailyLockedWidget(streakState: streakState);
          }

          // Playing or celebration visible
          final args = (puzzle: puzzle, mode: GameMode.daily);
          return Stack(
            children: [
              _DailyGameContent(
                args: args,
                onSolved: (result) {
                  setState(() => _solveResult = result);
                },
              ),
              // Celebration overlay — shown immediately after solve, before
              // the player taps "Awesome!" to dismiss it.
              if (_solveResult != null)
                StreakCelebrationOverlay(
                  result: _solveResult!,
                  onContinue: () {
                    setState(() => _solveResult = null);
                    // streakState.isCompletedToday is now true → locked state shown
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}

// ── Game content ──────────────────────────────────────────────────────────────

/// The in-play game layout for the daily puzzle.
///
/// Uses the shared game widgets (ClueDisplay, AnswerSlotsWidget, etc.) and
/// listens for the win event to trigger the streak update via [onSolved].
class _DailyGameContent extends ConsumerStatefulWidget {
  const _DailyGameContent({
    required this.args,
    required this.onSolved,
  });

  final GameArgs args;
  final void Function(DailySolveResult) onSolved;

  @override
  ConsumerState<_DailyGameContent> createState() =>
      _DailyGameContentState();
}

class _DailyGameContentState extends ConsumerState<_DailyGameContent> {
  bool _hasTriggeredSolve = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(gameControllerProvider(widget.args));

    // Listen for the win transition exactly once per session.
    ref.listen<GameState>(
      gameControllerProvider(widget.args),
      (prev, next) {
        if (!_hasTriggeredSolve &&
            (prev?.isWon ?? false) == false &&
            next.isWon) {
          _hasTriggeredSolve = true;
          _handleSolved();
        }
      },
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Clue card
            ClueDisplay(puzzle: widget.args.puzzle),
            const SizedBox(height: 22),

            // Progress bar
            _DailyProgressBar(args: widget.args),
            const SizedBox(height: 18),

            // Answer slots
            Center(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: AnswerSlotsWidget(args: widget.args),
              ),
            ),
            const SizedBox(height: 18),

            // Hint bar
            HintBar(args: widget.args),
            const SizedBox(height: 18),

            // Keyboard
            Expanded(
              child: Center(child: LetterKeyboardWidget(args: widget.args)),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _handleSolved() async {
    final result =
        await ref.read(streakNotifierProvider.notifier).onDailySolved();
    if (mounted) widget.onSolved(result);
  }
}

// ── Progress bar ──────────────────────────────────────────────────────────────

class _DailyProgressBar extends ConsumerWidget {
  const _DailyProgressBar({required this.args});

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

// ── Streak chip ───────────────────────────────────────────────────────────────

class _StreakChip extends StatelessWidget {
  const _StreakChip({required this.streak});

  final int streak;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: streak > 0
            ? colors.primaryContainer
            : colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.local_fire_department_rounded,
              size: 16,
              color:
                  streak > 0 ? colors.primary : colors.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(
            '$streak',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: streak > 0
                      ? colors.onPrimaryContainer
                      : colors.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}
