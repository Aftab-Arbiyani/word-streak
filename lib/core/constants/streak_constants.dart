/// Streak system configuration constants.
///
/// All streak-related tuning (freeze cost, milestones, daily pool epoch) lives
/// here so it can be adjusted without touching feature code.
abstract final class StreakConstants {
  // ── Streak Freeze ─────────────────────────────────────────────────────────

  /// Coin cost to purchase a Streak Freeze that protects the streak for
  /// exactly one missed calendar day.
  ///
  /// Design intent: this is a deliberate recurring coin sink. Players who
  /// care about maintaining a long streak will buy freezes regularly, giving
  /// coins an ongoing purpose that rewarded ads alone cannot fulfil.
  static const int streakFreezeCost = 75;

  // ── Milestone Bonuses ─────────────────────────────────────────────────────

  /// Maps streak length (days) → bonus coins awarded when that exact
  /// milestone is reached.
  ///
  /// Only the exact milestone day triggers the bonus — not every day after.
  /// Add additional entries here to create new milestones with no code change.
  ///
  /// Example: {7: 50} means "on day 7 of the streak, award 50 extra coins."
  static const Map<int, int> milestoneRewards = {
    7: 50,
    30: 150,
  };

  // ── Daily Puzzle Selection Epoch ──────────────────────────────────────────

  /// Fixed reference date for the deterministic daily-puzzle index formula.
  ///
  /// Formula (see DailySelectorService):
  ///   daysSinceEpoch = today.difference(epoch).inDays
  ///   index          = ((daysSinceEpoch % pool.length) + pool.length) % pool.length
  ///
  /// This epoch is a permanent constant — changing it shifts which puzzle
  /// appears on every historical date and must never be changed after launch.
  static const int epochYear  = 2024;
  static const int epochMonth = 1;
  static const int epochDay   = 1;

  // ── Daily Pool Size Documentation ─────────────────────────────────────────

  /// Number of puzzles in the MVP daily pool.
  /// Repeat horizon ≈ this many calendar days.
  static const int dailyPoolSizeMvp = 40;

  /// Recommended minimum pool size before public launch to avoid any puzzle
  /// repeating within the first year of operation.
  /// The index formula wraps automatically — just add entries to daily.json.
  static const int dailyPoolSizeRecommended = 365;
}
