import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/glass_decoration.dart';
import '../../core/errors/error_messages.dart';
import 'downloads_controller.dart';
import 'widgets/download_card.dart';
import 'widgets/download_skeleton.dart';
import '../../data/models/download_task.dart';

class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sections = ref.watch(downloadSectionsProvider);

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
              child: Text('Downloads', style: Theme.of(context).textTheme.headlineLarge),
            ),
          ),
          ...sections.when(
            loading: () => [const SliverToBoxAdapter(child: DownloadSkeleton())],
            error: (e, _) => [
              SliverFillRemaining(
                hasScrollBody: false,
                child: _Empty(icon: Icons.error_outline_rounded, title: 'Something went wrong', message: userMessage(e)),
              ),
            ],
            data: (s) => s.isEmpty
                ? [
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: _Empty(
                        icon: Icons.download_for_offline_outlined,
                        title: 'No downloads yet',
                        message: 'Paste a video link on the Home tab to get started.',
                      ),
                    ),
                  ]
                : [
                    ..._section(context, 'Active', s.active),
                    ..._section(context, 'Completed', s.completed),
                    ..._section(context, 'Failed or cancelled', s.stopped),
                  ],
          ),
          const SliverToBoxAdapter(child: SizedBox(height: kNavClearance)),
        ],
      ),
    );
  }

  List<Widget> _section(BuildContext context, String title, List<DownloadTask> items) {
    if (items.isEmpty) return const [];
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 20, 10),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              color: context.colors.textSecondary,
            ),
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        sliver: SliverList.builder(
          itemCount: items.length,
          itemBuilder: (_, i) => DownloadCard(key: ValueKey(items[i].id), taskId: items[i].id),
        ),
      ),
    ];
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.icon, required this.title, required this.message});

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 12 * (1 - t)), child: child),
      ),
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 56, color: c.textSecondary),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center, style: TextStyle(color: c.textSecondary)),
          ],
        ),
      ),
    );
  }
}
