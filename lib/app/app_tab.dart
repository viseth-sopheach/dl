import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AppTab {
  home('Home', Icons.home_outlined, Icons.home_rounded),
  downloads('Downloads', Icons.download_outlined, Icons.download_rounded),
  settings('Settings', Icons.tune_outlined, Icons.tune_rounded);

  const AppTab(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

final selectedTabProvider = StateProvider<AppTab>((ref) => AppTab.home);
