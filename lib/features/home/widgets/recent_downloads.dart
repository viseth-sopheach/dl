import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/glass_decoration.dart';
import '../../../app/widgets/feedback.dart';
import '../../../app/widgets/remote_thumbnail.dart';
import '../../../core/errors/result.dart';
import '../../../core/utils/format_utils.dart';
import '../../downloads/downloads_controller.dart';
import '../home_controller.dart';

class RecentDownloads extends ConsumerWidget {
  const RecentDownloads({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(recentDownloadsProvider);
    final c = context.colors;

    if (items.isEmpty) {
      return GlassSurface(
        radius: 20,
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            Icon(Icons.history_rounded, color: c.textSecondary),
            const SizedBox(width: 12),
            Expanded(
              child: Text('Finished downloads will appear here.', style: TextStyle(color: c.textSecondary)),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        for (final t in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassSurface(
              radius: 20,
              blur: 14,
              padding: const EdgeInsets.all(10),
              onTap: () async {
                final r = await ref.read(downloadActionsProvider).open(t);
                if (context.mounted && r is Err<void>) showMessage(context, r.failure.message);
              },
              child: Row(
                children: [
                  RemoteThumbnail(url: t.thumbnailUrl, width: 52, height: 52, radius: 12),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(
                          [t.qualityLabel, t.format.toUpperCase(), if (t.fileSize != null) formatBytes(t.fileSize!)]
                              .join(' • '),
                          style: TextStyle(color: c.textSecondary, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: c.textSecondary),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
