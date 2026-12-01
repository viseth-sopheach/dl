import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/glass_decoration.dart';
import '../../app/widgets/feedback.dart';
import '../../app/widgets/glass_dialog.dart';
import '../../core/di/providers.dart';
import '../../core/errors/error_messages.dart';
import '../../core/utils/format_utils.dart';
import '../../data/models/app_settings.dart';
import 'settings_controller.dart';

/// Keep in sync with `version:` in pubspec.yaml.
const _appVersion = '1.0.0';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsControllerProvider);
    final notifier = ref.read(settingsControllerProvider.notifier);
    final location = ref.watch(downloadLocationProvider).valueOrNull ?? '…';
    final c = context.colors;

    void update(AppSettings Function(AppSettings) change) => unawaited(notifier.update(change));

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, kNavClearance),
        children: [
          Text('Settings', style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 20),
          _Group('Appearance', [
            Padding(
              padding: const EdgeInsets.all(14),
              child: SizedBox(
                width: double.infinity,
                child: CupertinoSlidingSegmentedControl<AppThemeMode>(
                  groupValue: s.themeMode,
                  thumbColor: c.accent,
                  backgroundColor: c.track,
                  onValueChanged: (m) {
                    if (m != null) update((cur) => cur.copyWith(themeMode: m));
                  },
                  children: {
                    for (final (mode, label) in const [
                      (AppThemeMode.system, 'System'),
                      (AppThemeMode.light, 'Light'),
                      (AppThemeMode.dark, 'Dark'),
                    ])
                      mode: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          label,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: s.themeMode == mode ? c.onAccent : c.textPrimary,
                          ),
                        ),
                      ),
                  },
                ),
              ),
            ),
          ]),
          _Group('Downloads', [
            _Row(
              title: 'Default quality',
              value: _qualityLabel(s.defaultQuality),
              onTap: () async {
                final v = await _pick<QualityPreference>(context,
                    title: 'Default quality',
                    values: QualityPreference.values,
                    label: _qualityLabel,
                    current: s.defaultQuality);
                if (v != null) update((cur) => cur.copyWith(defaultQuality: v));
              },
            ),
            _Row(
              title: 'Default format',
              value: s.defaultFormat == FormatPreference.mp4 ? 'MP4 preferred' : 'Any',
              onTap: () async {
                final v = await _pick<FormatPreference>(context,
                    title: 'Default format',
                    values: FormatPreference.values,
                    label: (f) => f == FormatPreference.mp4 ? 'MP4 preferred' : 'Any',
                    current: s.defaultFormat);
                if (v != null) update((cur) => cur.copyWith(defaultFormat: v));
              },
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
              child: Row(
                children: [
                  const Expanded(child: Text('Concurrent downloads', style: TextStyle(fontSize: 16))),
                  Text('${s.maxConcurrentDownloads}',
                      style: TextStyle(color: c.textSecondary, fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(width: 8),
                ],
              ),
            ),
            Slider.adaptive(
              value: s.maxConcurrentDownloads.toDouble(),
              min: 1,
              max: 4,
              divisions: 3,
              label: '${s.maxConcurrentDownloads}',
              onChanged: (v) => update((cur) => cur.copyWith(maxConcurrentDownloads: v.round())),
            ),
          ]),
          _Group('Storage', [
            _Row(
              title: 'Download location',
              value: location,
              onTap: s.downloadDirectory == null
                  ? null
                  : () => update((cur) => cur.copyWith(clearDownloadDirectory: true)),
              hint: s.downloadDirectory == null ? null : 'Tap to reset to default',
            ),
            _Row(title: 'Clear temporary files', onTap: () => _clearTemp(context, ref)),
            _Row(title: 'Clear download history', destructive: true, onTap: () => _clearHistory(context, ref)),
          ]),
          _Group('Behavior', [
            _SwitchRow(
              title: 'Auto-start download',
              value: s.autoStartDownload,
              onChanged: (v) => update((cur) => cur.copyWith(autoStartDownload: v)),
            ),
            _SwitchRow(
              title: 'Confirm before downloading',
              value: s.confirmBeforeDownloading,
              onChanged: (v) => update((cur) => cur.copyWith(confirmBeforeDownloading: v)),
            ),
          ]),
          _Group('About', [
            const _Row(title: 'Version', value: _appVersion),
            _Row(
              title: 'Licenses',
              onTap: () => showLicensePage(context: context, applicationName: 'VidGlass', applicationVersion: _appVersion),
            ),
            _Row(title: 'Privacy', onTap: () => _showPrivacy(context)),
          ]),
        ],
      ),
    );
  }

  static String _qualityLabel(QualityPreference q) =>
      q == QualityPreference.highest ? 'Highest available' : '${q.maxHeight}p';

  static Future<void> _clearTemp(BuildContext context, WidgetRef ref) async {
    final ok = await showGlassConfirm(
      context,
      title: 'Clear temporary files?',
      message: 'Partial files of unfinished downloads are kept.',
      confirmLabel: 'Clear',
    );
    if (!ok || !context.mounted) return;
    try {
      final freed = await ref.read(settingsActionsProvider).clearTemp();
      if (context.mounted) showMessage(context, 'Freed ${formatBytes(freed)}.');
    } on Object catch (e) {
      if (context.mounted) showMessage(context, userMessage(e));
    }
  }

  static Future<void> _clearHistory(BuildContext context, WidgetRef ref) async {
    final ok = await showGlassConfirm(
      context,
      title: 'Clear download history?',
      message: 'Finished, failed and cancelled entries are removed. Saved videos stay on your device.',
      confirmLabel: 'Clear',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    try {
      await ref.read(settingsActionsProvider).clearHistory();
      if (context.mounted) showMessage(context, 'History cleared.');
    } on Object catch (e) {
      if (context.mounted) showMessage(context, userMessage(e));
    }
  }

  static void _showPrivacy(BuildContext context) => showAdaptiveDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog.adaptive(
          title: const Text('Privacy'),
          content: const Text(
            'VidGlass works entirely on your device. There is no VidGlass server: links you '
            'enter and videos you download are never uploaded anywhere by this app. Network '
            'requests go directly from your device to the video source.',
          ),
          actions: [TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('OK'))],
        ),
      );

  static Future<T?> _pick<T>(
    BuildContext context, {
    required String title,
    required List<T> values,
    required String Function(T) label,
    required T current,
  }) =>
      showModalBottomSheet<T>(
        context: context,
        backgroundColor: Colors.transparent,
        elevation: 0,
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: GlassSurface(
              radius: 28,
              blur: 30,
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(title, style: Theme.of(ctx).textTheme.titleLarge),
                  ),
                  for (final v in values)
                    ListTile(
                      title: Text(label(v)),
                      trailing: v == current ? Icon(Icons.check_rounded, color: ctx.colors.accent) : null,
                      onTap: () => Navigator.of(ctx).pop(v),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
}

class _Group extends StatelessWidget {
  const _Group(this.title, this.children);

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 10),
            child: Text(
              title.toUpperCase(),
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 0.4, color: c.textSecondary),
            ),
          ),
          GlassSurface(
            radius: 22,
            blur: 16,
            child: Column(children: children),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.title, this.value, this.hint, this.onTap, this.destructive = false});

  final String title;
  final String? value;
  final String? hint;
  final VoidCallback? onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 16, color: destructive ? c.danger : c.textPrimary)),
                if (hint != null)
                  Text(hint!, style: TextStyle(fontSize: 12, color: c.accent)),
              ],
            ),
          ),
          if (value != null)
            Flexible(
              child: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Text(
                  value!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(color: c.textSecondary, fontSize: 15),
                ),
              ),
            ),
          if (onTap != null && value != null && hint == null)
            Icon(Icons.chevron_right_rounded, color: c.textSecondary),
        ],
      ),
    );
    return onTap == null
        ? row
        : Semantics(button: true, label: title, child: Pressable(onTap: onTap, scale: 0.99, child: row));
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({required this.title, required this.value, required this.onChanged});

  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 16, right: 10),
        child: Row(
          children: [
            Expanded(child: Text(title, style: const TextStyle(fontSize: 16))),
            Switch.adaptive(value: value, onChanged: onChanged),
          ],
        ),
      );
}
