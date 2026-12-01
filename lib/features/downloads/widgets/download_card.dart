import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/glass_decoration.dart';
import '../../../app/widgets/feedback.dart';
import '../../../app/widgets/glass_dialog.dart';
import '../../../app/widgets/remote_thumbnail.dart';
import '../../../core/di/providers.dart';
import '../../../core/errors/result.dart';
import '../../../core/utils/format_utils.dart';
import '../../../data/models/download_status.dart';
import '../../../data/models/download_task.dart';
import '../downloads_controller.dart';

/// Watches only its own task, so a progress tick rebuilds just this card.
class DownloadCard extends ConsumerWidget {
  const DownloadCard({super.key, required this.taskId});

  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final task = ref.watch(downloadTaskProvider(taskId)).valueOrNull ??
        ref.read(downloadManagerProvider).taskById(taskId);
    if (task == null) return const SizedBox.shrink();
    final c = context.colors;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassSurface(
        radius: 22,
        blur: 16,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RemoteThumbnail(url: task.thumbnailUrl, width: 72, height: 72),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(task.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(_subtitle(task), style: TextStyle(color: c.textSecondary, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
            if (task.status.isActive || task.status == DownloadStatus.processing) ...[
              const SizedBox(height: 14),
              _Progress(task: task),
            ],
            if (task.status == DownloadStatus.failed && task.errorMessage != null) ...[
              const SizedBox(height: 10),
              Text(task.errorMessage!, style: TextStyle(color: c.danger, fontSize: 13)),
            ],
            const SizedBox(height: 6),
            _Actions(task: task),
          ],
        ),
      ),
    );
  }

  static String _subtitle(DownloadTask t) {
    final parts = [t.qualityLabel, t.format.toUpperCase()];
    if (t.status == DownloadStatus.completed && t.fileSize != null) parts.add(formatBytes(t.fileSize!));
    if (t.status != DownloadStatus.downloading && t.status != DownloadStatus.completed) {
      parts.add(switch (t.status) {
        DownloadStatus.queued => 'Waiting',
        DownloadStatus.starting => 'Starting',
        DownloadStatus.paused => 'Paused',
        DownloadStatus.processing => 'Processing',
        DownloadStatus.failed => 'Failed',
        DownloadStatus.cancelled => 'Cancelled',
        _ => '',
      });
    }
    return parts.where((p) => p.isNotEmpty).join(' • ');
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.task});

  final DownloadTask task;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final indeterminate = task.status == DownloadStatus.starting ||
        task.status == DownloadStatus.processing ||
        task.progress == null;
    final style = TextStyle(color: c.textSecondary, fontSize: 12.5);
    final total = task.fileSize;
    final showLive = task.status == DownloadStatus.downloading && task.speedBytesPerSecond > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(end: task.progress ?? 0),
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          builder: (_, value, __) => ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: indeterminate ? null : value,
              minHeight: 6,
              backgroundColor: c.track,
              valueColor: AlwaysStoppedAnimation(c.accent),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                '${formatBytes(task.downloadedBytes)} / ${total == null ? '—' : formatBytes(total)}',
                style: style,
              ),
            ),
            Text(formatPercent(task.progress), style: style.copyWith(fontWeight: FontWeight.w600)),
          ],
        ),
        if (showLive)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              [
                formatSpeed(task.speedBytesPerSecond),
                if (task.etaSeconds != null) 'ETA ${formatEta(task.etaSeconds!)}',
              ].join('  •  '),
              style: style,
            ),
          ),
      ],
    );
  }
}

class _Actions extends ConsumerWidget {
  const _Actions({required this.task});

  final DownloadTask task;

  Future<void> _run(BuildContext context, Future<Result<void>> future) async {
    final result = await future;
    if (context.mounted && result is Err<void>) showMessage(context, result.failure.message);
  }

  Rect? _origin(BuildContext context) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.read(downloadActionsProvider);
    final c = context.colors;
    final id = task.id;

    final buttons = switch (task.status) {
      DownloadStatus.queued || DownloadStatus.starting || DownloadStatus.downloading => [
          _Btn('Pause', Icons.pause_rounded, () => _run(context, a.pause(id))),
          _Btn('Cancel', Icons.close_rounded, () => _run(context, a.cancel(id)), color: c.danger),
        ],
      DownloadStatus.paused => [
          _Btn('Resume', Icons.play_arrow_rounded, () => _run(context, a.resume(id))),
          _Btn('Cancel', Icons.close_rounded, () => _run(context, a.cancel(id)), color: c.danger),
        ],
      DownloadStatus.processing => [
          _Btn('Cancel', Icons.close_rounded, () => _run(context, a.cancel(id)), color: c.danger),
        ],
      DownloadStatus.failed || DownloadStatus.cancelled => [
          _Btn('Retry', Icons.refresh_rounded, () => _run(context, a.retry(id))),
          _Btn('Remove', Icons.delete_outline_rounded, () => _run(context, a.remove(id)), color: c.danger),
        ],
      DownloadStatus.completed => [
          _Btn('Open', Icons.play_circle_outline_rounded, () => _run(context, a.open(task))),
          _Btn('Share', Icons.ios_share_rounded, () => _run(context, a.share(task, origin: _origin(context)))),
          _Btn('Delete', Icons.delete_outline_rounded, () async {
            final ok = await showGlassConfirm(
              context,
              title: 'Delete video?',
              message: 'The file will be removed from this device.',
              confirmLabel: 'Delete',
              destructive: true,
            );
            if (ok && context.mounted) await _run(context, a.remove(id, deleteFile: true));
          }, color: c.danger),
        ],
    };

    return Wrap(spacing: 4, children: buttons);
  }
}

class _Btn extends StatelessWidget {
  const _Btn(this.label, this.icon, this.onPressed, {this.color});

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) => TextButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: color == null ? null : TextButton.styleFrom(foregroundColor: color),
      );
}
