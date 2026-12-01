import 'package:flutter/material.dart';

/// Single source of truth for every color used by widgets.
/// Only two palettes exist: light and dark.
@immutable
final class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.glassFill,
    required this.glassBorder,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.onAccent,
    required this.success,
    required this.danger,
    required this.shadow,
  });

  final Color background;
  final Color surface;
  final Color glassFill;
  final Color glassBorder;
  final Color textPrimary;
  final Color textSecondary;
  final Color accent;
  final Color onAccent;
  final Color success;
  final Color danger;
  final Color shadow;

  static const light = AppColors(
    background: Color(0xFFF2F2F7),
    surface: Color(0xFFFFFFFF),
    glassFill: Color(0xB8FFFFFF),
    glassBorder: Color(0x14000000),
    textPrimary: Color(0xFF000000),
    textSecondary: Color(0x993C3C43),
    accent: Color(0xFF007AFF),
    onAccent: Color(0xFFFFFFFF),
    success: Color(0xFF34C759),
    danger: Color(0xFFFF3B30),
    shadow: Color(0x14000000),
  );

  static const dark = AppColors(
    background: Color(0xFF000000),
    surface: Color(0xFF1C1C1E),
    glassFill: Color(0x992C2C2E),
    glassBorder: Color(0x26FFFFFF),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0x99EBEBF5),
    accent: Color(0xFF0A84FF),
    onAccent: Color(0xFFFFFFFF),
    success: Color(0xFF30D158),
    danger: Color(0xFFFF453A),
    shadow: Color(0x66000000),
  );

  /// Subtle neutral used for progress tracks and skeletons.
  Color get track => textSecondary.withValues(alpha: 0.18);

  @override
  AppColors copyWith({
    Color? background,
    Color? surface,
    Color? glassFill,
    Color? glassBorder,
    Color? textPrimary,
    Color? textSecondary,
    Color? accent,
    Color? onAccent,
    Color? success,
    Color? danger,
    Color? shadow,
  }) =>
      AppColors(
        background: background ?? this.background,
        surface: surface ?? this.surface,
        glassFill: glassFill ?? this.glassFill,
        glassBorder: glassBorder ?? this.glassBorder,
        textPrimary: textPrimary ?? this.textPrimary,
        textSecondary: textSecondary ?? this.textSecondary,
        accent: accent ?? this.accent,
        onAccent: onAccent ?? this.onAccent,
        success: success ?? this.success,
        danger: danger ?? this.danger,
        shadow: shadow ?? this.shadow,
      );

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      glassFill: mix(glassFill, other.glassFill),
      glassBorder: mix(glassBorder, other.glassBorder),
      textPrimary: mix(textPrimary, other.textPrimary),
      textSecondary: mix(textSecondary, other.textSecondary),
      accent: mix(accent, other.accent),
      onAccent: mix(onAccent, other.onAccent),
      success: mix(success, other.success),
      danger: mix(danger, other.danger),
      shadow: mix(shadow, other.shadow),
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
