import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Network thumbnail with decode-size caching, fade-in and a safe fallback.
class RemoteThumbnail extends StatelessWidget {
  const RemoteThumbnail({super.key, required this.url, this.width, this.height, this.radius = 14});

  final String? url;
  final double? width;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final placeholder = ColoredBox(
      color: c.track,
      child: Center(child: Icon(Icons.movie_outlined, color: c.textSecondary)),
    );
    final link = url;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            placeholder,
            if (link != null)
              Image.network(
                link,
                fit: BoxFit.cover,
                cacheWidth: ((width ?? 480) * dpr).round(),
                gaplessPlayback: true,
                errorBuilder: (_, __, ___) => placeholder,
                frameBuilder: (_, child, frame, sync) => sync
                    ? child
                    : AnimatedOpacity(
                        opacity: frame == null ? 0 : 1,
                        duration: const Duration(milliseconds: 250),
                        child: child,
                      ),
              ),
          ],
        ),
      ),
    );
  }
}
