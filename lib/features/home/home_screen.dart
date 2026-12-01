import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_tab.dart';
import '../../app/routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/glass_decoration.dart';
import 'home_controller.dart';
import 'widgets/recent_downloads.dart';
import 'widgets/supported_platforms.dart';
import 'widgets/url_input_field.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _controller = TextEditingController();
  StreamSubscription<String>? _shareSub;

  @override
  void initState() {
    super.initState();
    final handler = ref.read(incomingShareHandlerProvider);
    _shareSub = handler.texts.listen(_onShared);
    handler.initialText().then((text) {
      if (text != null && mounted) _onShared(text);
    });
    _controller.addListener(() => ref.read(homeControllerProvider.notifier).clearError());
  }

  @override
  void dispose() {
    _shareSub?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onShared(String text) {
    ref.read(selectedTabProvider.notifier).state = AppTab.home;
    _controller.text = text;
    _analyze();
  }

  Future<void> _analyze() async {
    FocusScope.of(context).unfocus();
    final info = await ref.read(homeControllerProvider.notifier).analyze(_controller.text);
    if (info != null && mounted) await AppRoutes.videoInfo(context, info);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(homeControllerProvider);
    final c = context.colors;
    final theme = Theme.of(context).textTheme;

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, kNavClearance),
            sliver: SliverList.list(children: [
              Text('VidGlass', style: theme.headlineLarge),
              const SizedBox(height: 4),
              Text('Paste a video URL', style: theme.bodyLarge?.copyWith(color: c.textSecondary)),
              const SizedBox(height: 24),
              UrlInputField(controller: _controller, onSubmitted: _analyze, enabled: !state.loading),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: state.error == null
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: const EdgeInsets.fromLTRB(6, 12, 6, 0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.error_outline_rounded, size: 18, color: c.danger),
                            const SizedBox(width: 8),
                            Expanded(child: Text(state.error!, style: TextStyle(color: c.danger, fontSize: 14))),
                          ],
                        ),
                      ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: state.loading ? null : _analyze,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: state.loading
                      ? SizedBox(
                          key: const ValueKey('busy'),
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: c.onAccent),
                        )
                      : const Text('Analyze Video', key: ValueKey('idle')),
                ),
              ),
              const SizedBox(height: 32),
              _SectionTitle('Supported platforms', color: c.textSecondary),
              const SupportedPlatforms(),
              const SizedBox(height: 32),
              _SectionTitle('Recent downloads', color: c.textSecondary),
              const RecentDownloads(),
            ]),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 12),
        child: Text(
          text,
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 0.4, color: color),
        ),
      );
}
