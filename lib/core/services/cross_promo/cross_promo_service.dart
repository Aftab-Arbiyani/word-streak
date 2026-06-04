import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:installed_apps/installed_apps.dart';

import '../../../models/sibling_app.dart';

// ── Interface ─────────────────────────────────────────────────────────────────

/// Returns sibling apps that should be promoted on this device.
///
/// Filters out apps that are already installed so the player is never shown
/// a promo for something they already have.
///
/// CONTRACT: never throws — returns an empty list on any failure so callers
/// can always render nothing safely.
abstract class CrossPromoService {
  /// Loads the config and returns only the apps NOT already installed.
  Future<List<SiblingApp>> getPromoApps();
}

// ── Implementation ────────────────────────────────────────────────────────────

class CrossPromoServiceImpl implements CrossPromoService {
  const CrossPromoServiceImpl();

  static const String _configAsset = 'assets/cross_promo/cross_promo.json';

  @override
  Future<List<SiblingApp>> getPromoApps() async {
    try {
      final apps = await _loadConfig();
      final result = <SiblingApp>[];

      for (final app in apps) {
        final installed = await _isInstalled(app.androidPackage);
        if (!installed) result.add(app);
      }

      return result;
    } catch (e, st) {
      debugPrint('[CrossPromo] Failed to load promo apps: $e\n$st');
      return [];
    }
  }

  Future<List<SiblingApp>> _loadConfig() async {
    final raw = await rootBundle.loadString(_configAsset);
    final decoded = json.decode(raw) as Map<String, dynamic>;
    final siblings = decoded['siblings'] as List<dynamic>;
    return siblings
        .cast<Map<String, dynamic>>()
        .map(SiblingApp.fromJson)
        .toList();
  }

  /// Returns true if [packageId] is installed on this device.
  ///
  /// Uses `installed_apps` which wraps Android's PackageManager.getPackageInfo().
  /// On Android 11+ the package must be listed in `<queries>` in
  /// AndroidManifest.xml — see `android/app/src/main/AndroidManifest.xml`.
  ///
  /// Returns false on any error (e.g. on iOS where this check is unavailable)
  /// — a safe fallback since the user can still visit the store page and find
  /// the app already installed.
  Future<bool> _isInstalled(String packageId) async {
    try {
      return await InstalledApps.isAppInstalled(packageId) ?? false;
    } catch (_) {
      return false;
    }
  }
}

// ── Riverpod providers ────────────────────────────────────────────────────────

final crossPromoServiceProvider = Provider<CrossPromoService>((ref) {
  return const CrossPromoServiceImpl();
});

/// Cached list of sibling apps not yet installed on this device.
/// Resolves to an empty list if the config is missing or corrupt.
final promoAppsProvider = FutureProvider<List<SiblingApp>>((ref) {
  return ref.read(crossPromoServiceProvider).getPromoApps();
});
