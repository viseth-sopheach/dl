import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_tab.dart';
import '../../app/theme/app_colors.dart';
import '../../app/widgets/feedback.dart';
import '../../app/widgets/glass_dialog.dart';
import '../../app/widgets/remote_thumbnail.dart';
import '../../core/di/providers.dart';
import '../../core/errors/result.dart';
import '../../core/utils/format_utils.dart';
import '../../data/models/video_info.dart';
import '../downloads/downloads_controller.dart';
import 'video_controller.dart';
import 'widgets/quality_selector.dart';

class VideoInfoScreen extends ConsumerStatefulWidget {
  const VideoInfoScreen({super.key, required this.info});

  final VideoInfo info;

  @override
  ConsumerState<VideoInfoScreen> createState() => _VideoInfoScreenState();
}

class _VideoInfoScreenState extends ConsumerState<VideoInfoScreen> {
  bool _starting = false;

  Future<void> _download() async {
    final quality = ref.read(videoSelectionProvider(widget.info));
    if (quality == null || _starting) return;
    final settings = ref.read(settingsControllerProvider);

    if (settings.confirmBeforeDownloading) {
      final ok = await showGlassConfirm(
        context,
        title: 'Download video?',
        message: '${widget.info.title}\n${quality.label} • ${quality.format.label}',
        confirmLabel: 'Download',
      );
      if (!ok || !mounted) return;
    }

    setState(() => _starting = true);
    final result = await ref
        .read(downloadActionsProvider)
        .start(widget.info, quality, autoStart: settings.autoStartDownload);
    if (!mounted) return;
    setState(() => _starting = false);

    switch (result) {
      case Ok():
        showMessage(
          context,
          settings.autoStartDownload ? 'Download started.' : 'Added to Downloads. Resume it when ready.',
        );
        ref.read(selectedTabProvider.notifier).state = AppTab.downloads;
        Navigator.of(context).popUntil((r) => r.isFirst);
      case Err(:final failure):
        showMessage(context, failure.message, aboveNav: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.info;
    final selected = ref.watch(videoSelectionProvider(info));
    final c = context.colors;

    return Scaffold(
      appBar: AppBar(title: Text(info.platform.displayName)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: RemoteThumbnail(url: info.thumbnailUrl?.toString(), radius: 22),
          ),
          const SizedBox(height: 18),
          Text(info.title, maxLines: 4, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              if (info.author != null) _Meta(Icons.person_outline_rounded, info.author!),
              _Meta(Icons.public_rounded, info.platform.displayName),
              if (info.duration != null) _Meta(Icons.schedule_rounded, formatDuration(info.duration!)),
            ],
          ),
          const SizedBox(height: 28),
          Text('QUALITY',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 0.4, color: c.textSecondary)),
          const SizedBox(height: 12),
          QualitySelector(
            qualities: info.qualities,
            selected: selected,
            onSelected: ref.read(videoSelectionProvider(info).notifier).choose,
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: FilledButton(
            onPressed: (selected == null || _starting) ? null : _download,
            child: _starting
                ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: c.onAccent))
                : Text(selected == null ? 'No downloadable quality' : 'Download ${selected.label}'),
          ),
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: c.textSecondary),
        const SizedBox(width: 5),
        Text(text, style: TextStyle(color: c.textSecondary, fontSize: 14)),
      ],
    );
  }
}
