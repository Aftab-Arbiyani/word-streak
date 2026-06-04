import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/economy_constants.dart';
import '../storage/storage_service.dart';

// ── Coin balance (reactive) ───────────────────────────────────────────────────

/// Exposes [StorageService.coinBalance] as a reactive stream.
///
/// All coin mutations go through [CoinNotifier] so the in-memory state stays
/// in sync with SharedPreferences.
class CoinNotifier extends StateNotifier<int> {
  CoinNotifier(this._storage) : super(_storage.coinBalance);

  final StorageService _storage;

  /// Re-reads the balance from storage. Call after [StorageService.resetProgress].
  void reload() => state = _storage.coinBalance;

  /// Awards [amount] coins.
  Future<void> earn(int amount) async {
    await _storage.addCoins(amount);
    state = _storage.coinBalance;
  }

  /// Spends [amount] coins. Returns `false` if balance is insufficient.
  Future<bool> spend(int amount) async {
    final ok = await _storage.spendCoins(amount);
    if (ok) state = _storage.coinBalance;
    return ok;
  }
}

final coinNotifierProvider =
    StateNotifierProvider<CoinNotifier, int>((ref) {
  return CoinNotifier(ref.read(storageServiceProvider));
});

// ── Interstitial counter ──────────────────────────────────────────────────────

/// Increments the practice-level completion counter by 1.
///
/// Call this in [GameScreen] when a practice puzzle is won — BEFORE the
/// WinOverlay's "Continue" button fires [checkAndResetInterstitialIfDue].
Future<void> incrementPracticeCount(StorageService storage) async {
  await storage.setPracticeLevelsSinceInterstitial(
    storage.practiceLevelsSinceInterstitial + 1,
  );
}

/// Returns `true` when an interstitial ad is due and resets the counter.
///
/// Call this from the WinOverlay "Continue" handler — AFTER the win is
/// registered and BEFORE navigating away. If this returns `true`, the caller
/// should show the interstitial then navigate on dismissal.
///
/// Separated from [incrementPracticeCount] so the decision to show an ad
/// happens at the moment navigation is about to occur, not at win time.
Future<bool> checkAndResetInterstitialIfDue(StorageService storage) async {
  final count = storage.practiceLevelsSinceInterstitial;
  if (count >= EconomyConstants.interstitialAfterEveryN) {
    await storage.setPracticeLevelsSinceInterstitial(0);
    return true;
  }
  return false;
}

// ── Insufficient-coins dialog ─────────────────────────────────────────────────

/// Shows a "not enough coins" dialog.
///
/// [offerAd] enables a "Watch Ad" action which fires [onWatchAd].
/// Set [offerAd] to true when a rewarded ad is loaded and the device is online.
void showInsufficientCoinsDialog(
  BuildContext context, {
  required int cost,
  required int balance,
  bool offerAd = false,
  VoidCallback? onWatchAd,
}) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.monetization_on_outlined, size: 32),
      title: const Text('Not enough coins'),
      content: Text(
        'This hint costs $cost coins.\nYou have $balance coins.',
      ),
      actions: [
        if (offerAd && onWatchAd != null)
          TextButton.icon(
            icon: const Icon(Icons.play_circle_outline_rounded),
            label: const Text('Watch Ad (+20)'),
            onPressed: () {
              Navigator.pop(ctx);
              onWatchAd();
            },
          ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}
