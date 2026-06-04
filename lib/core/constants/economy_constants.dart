/// All coin economy values in one place.
///
/// Adjust these constants to tune the game economy without touching feature
/// code. Design intent:
///   - Coins are the *convenience* currency: pay them for instant hints.
///   - Rewarded ads are the *free-but-slow* alternative.
///   - The Streak Freeze is a deliberate recurring coin sink — it gives coins
///     a meaningful ongoing purpose that rewarded ads cannot fully replace.
///   - Routine hinting must remain a coin sink; the rewarded-ad hint shortcut
///     is rate-limited by [rewardedAdHintCooldown].
///
/// See also: [StreakConstants] for streak-specific milestone and freeze values.
abstract final class EconomyConstants {
  // ── Starting balance ──────────────────────────────────────────────────────
  static const int startingCoins = 100;

  // ── Earnings ──────────────────────────────────────────────────────────────
  /// Coins awarded for completing the daily challenge puzzle.
  static const int coinsPerDailyPuzzle = 15;

  /// Coins awarded for completing a practice level.
  static const int coinsPerPracticePuzzle = 10;

  /// Coins awarded for completing all puzzles in a difficulty pack.
  static const int coinsPerPackComplete = 100;

  /// Coins awarded for watching a rewarded ad.
  static const int coinsPerRewardedAd = 20;

  // ── Hint costs ────────────────────────────────────────────────────────────
  static const int revealLetterCost = 25;
  static const int removeWrongLettersCost = 50;
  static const int skipPuzzleCost = 100;

  // ── Rate limiting ─────────────────────────────────────────────────────────
  /// Minimum number of levels a player must complete before the "watch ad
  /// instead of paying coins" hint shortcut is offered again. Prevents
  /// rewarded ads from completely replacing the coin sink.
  static const int rewardedAdHintCooldown = 3;

  // ── Interstitial cadence ──────────────────────────────────────────────────
  /// Show an interstitial after every N completed *practice* levels.
  /// Interstitials are NEVER shown around the daily puzzle solve.
  static const int interstitialAfterEveryN = 5;

  // ── Keyboard tile counts ──────────────────────────────────────────────────
  /// Number of decoy (wrong) letters added to the keyboard tile pool.
  /// Actual tile count = uniqueAnswerLetters + min(decoyCount, remainingAlphabet).
  static const int keyboardDecoyCount = 6;

  /// Maximum total tiles rendered regardless of answer length + decoys.
  /// If the answer has more unique letters than this - 1, the cap is overridden
  /// to ensure all answer letters are always present.
  static const int keyboardMaxTiles = 18;

  // ── "Remove Ads" entitlement hook ─────────────────────────────────────────
  // Design placeholder — not implemented in MVP. When a "Remove Ads" IAP is
  // added, read this flag from the entitlement store and pass it throughout
  // the ad layer. Setting it to true here disables all AdMob requests.
  // static const bool adsEnabled = true;
}
