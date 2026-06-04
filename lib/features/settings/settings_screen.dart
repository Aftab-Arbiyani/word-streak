import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/ad_constants.dart';
import '../../core/services/ads/consent_service.dart';
import '../../core/services/audio_service.dart';
import '../../core/services/economy_service.dart';
import '../../core/services/streak_service.dart';
import '../../core/storage/storage_service.dart';
import '../home/widgets/cross_promo_card.dart';

/// Full settings screen.
///
/// Sections:
///   Sound & Music — persisted toggles wired to [AudioService].
///   Progress      — coin balance display + Reset Progress.
///   About         — Privacy Policy, Rate App, Privacy Options (UMP stub).
///   More Games    — cross-promo card.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late bool _soundEnabled;
  late bool _musicEnabled;

  @override
  void initState() {
    super.initState();
    final storage = ref.read(storageServiceProvider);
    _soundEnabled = storage.soundEnabled;
    _musicEnabled = storage.musicEnabled;
  }

  Future<void> _toggleSound(bool value) async {
    await ref.read(storageServiceProvider).setSoundEnabled(value);
    await ref.read(audioServiceProvider).setSoundEnabled(value);
    setState(() => _soundEnabled = value);
  }

  Future<void> _toggleMusic(bool value) async {
    await ref.read(storageServiceProvider).setMusicEnabled(value);
    await ref.read(audioServiceProvider).setMusicEnabled(value);
    setState(() => _musicEnabled = value);
  }

  Future<void> _resetProgress() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset progress?'),
        content: const Text(
          'This will reset your streak, coins, and completed levels. '
          'Your sound and music settings will be kept.\n\n'
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await ref.read(storageServiceProvider).resetProgress();

    // Reload in-memory state so streak and coins display resets immediately.
    ref.read(streakNotifierProvider.notifier).loadFromStorage();
    ref.read(coinNotifierProvider.notifier).reload();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Progress has been reset.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open link.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final coins = ref.watch(coinNotifierProvider);
    final streakState = ref.watch(streakNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          // ── Sound & Music ───────────────────────────────────────────────
          _SectionHeader('Sound & Music'),
          SwitchListTile(
            secondary: const Icon(Icons.volume_up_rounded),
            title: const Text('Sound Effects'),
            value: _soundEnabled,
            onChanged: _toggleSound,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.music_note_rounded),
            title: const Text('Background Music'),
            value: _musicEnabled,
            onChanged: _toggleMusic,
          ),

          const Divider(height: 1),

          // ── Progress ────────────────────────────────────────────────────
          _SectionHeader('Progress'),
          ListTile(
            leading: const Icon(Icons.monetization_on_rounded),
            title: const Text('Coin Balance'),
            trailing: Text(
              '$coins coins',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: colors.secondary,
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.local_fire_department_rounded),
            title: const Text('Current Streak'),
            trailing: Text(
              '${streakState.currentStreak} days',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: colors.primary,
              ),
            ),
          ),
          ListTile(
            leading: Icon(Icons.delete_forever_rounded,
                color: colors.error),
            title: Text('Reset Progress',
                style: TextStyle(color: colors.error)),
            subtitle: const Text('Clears streak, coins, and completed levels'),
            onTap: _resetProgress,
          ),

          const Divider(height: 1),

          // ── About ───────────────────────────────────────────────────────
          _SectionHeader('About'),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy Policy'),
            trailing: const Icon(Icons.open_in_new_rounded, size: 16),
            onTap: () => _openUrl(AdConstants.privacyPolicyUrl),
          ),
          ListTile(
            leading: const Icon(Icons.star_rate_rounded),
            title: const Text('Rate the App'),
            trailing: const Icon(Icons.open_in_new_rounded, size: 16),
            onTap: () => _openUrl(
              'https://play.google.com/store/apps/details?id=${AdConstants.wordStreakPackage}',
            ),
          ),
          ListTile(
            leading: const Icon(Icons.manage_accounts_rounded),
            title: const Text('Privacy Options'),
            subtitle:
                const Text('Manage ad personalisation consent'),
            onTap: () =>
                ref.read(consentServiceProvider).showPrivacyOptionsForm(),
          ),

          const Divider(height: 1),

          // ── More Games ──────────────────────────────────────────────────
          _SectionHeader('More Games'),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: CrossPromoCard(mode: CrossPromoCardMode.full),
          ),

          const SizedBox(height: 32),
          Center(
            child: Text(
              'Word Streak v1.0.0',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: colors.outline),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
      ),
    );
  }
}
