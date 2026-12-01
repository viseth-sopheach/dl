import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/glass_decoration.dart';
import '../../../core/utils/format_utils.dart';
import '../../../data/models/video_quality.dart';

/// Lists only the qualities the source actually reported.
class QualitySelector extends StatelessWidget {
  const QualitySelector({
    super.key,
    required this.qualities,
    required this.selected,
    required this.onSelected,
  });

  final List<VideoQuality> qualities;
  final VideoQuality? selected;
  final ValueChanged<VideoQuality> onSelected;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (var i = 0; i < qualities.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _QualityTile(
                quality: qualities[i],
                isBest: i == 0,
                isSelected: qualities[i].id == selected?.id,
                onTap: () => onSelected(qualities[i]),
              ),
            ),
        ],
      );
}

class _QualityTile extends StatelessWidget {
  const _QualityTile({
    required this.quality,
    required this.isBest,
    required this.isSelected,
    required this.onTap,
  });

  final VideoQuality quality;
  final bool isBest;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final details = [
      quality.format.label,
      if (quality.estimatedBytes != null) '~${formatBytes(quality.estimatedBytes!)}',
      if (quality.requiresMux) 'video + audio',
    ].join(' • ');

    return Semantics(
      button: true,
      selected: isSelected,
      child: Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: c.glassFill,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isSelected ? c.accent : c.glassBorder,
              width: isSelected ? 1.6 : 0.8,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(quality.label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                        if (isBest) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: c.accent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text('Highest available',
                                style: TextStyle(color: c.accent, fontSize: 11, fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(details, style: TextStyle(color: c.textSecondary, fontSize: 13)),
                  ],
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
                child: Icon(
                  isSelected ? Icons.check_circle_rounded : Icons.circle_outlined,
                  key: ValueKey(isSelected),
                  color: isSelected ? c.accent : c.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
