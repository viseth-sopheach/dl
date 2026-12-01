import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/glass_decoration.dart';
import '../../../data/models/video_platform.dart';

class SupportedPlatforms extends StatelessWidget {
  const SupportedPlatforms({super.key});

  static const _platforms = [
    (VideoPlatform.tiktok, Icons.music_note_rounded),
    (VideoPlatform.youtube, Icons.play_circle_fill_rounded),
    (VideoPlatform.facebook, Icons.facebook_rounded),
    (VideoPlatform.instagram, Icons.camera_alt_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final (platform, icon) in _platforms)
          GlassSurface(
            radius: 16,
            blur: 12,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: c.accent),
                const SizedBox(width: 8),
                Text(platform.displayName, style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
          ),
      ],
    );
  }
}
