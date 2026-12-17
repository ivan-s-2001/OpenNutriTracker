import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/app_design.dart';

TextTheme appTextTheme(
  AppPalette palette, {
  AppDesignVariant variant = AppDesignVariant.original,
}) => variant == AppDesignVariant.original
    ? _originalTextTheme(palette)
    : _customTextTheme(palette);

/// Friendly, highly readable type. Nunito carries everything — rounded enough to
/// feel warm, calm enough to stay legible in dense lists. Heavy weights give the
/// hero numbers presence without needing a separate display face.
TextTheme _originalTextTheme(AppPalette p) {
  const f = 'Nunito';
  TextStyle s(double size, FontWeight w, {double spacing = 0, Color? color}) =>
      TextStyle(fontFamily: f, fontSize: size, fontWeight: w, letterSpacing: spacing, color: color ?? p.textStrong);
  return TextTheme(
    displayLarge: s(57, FontWeight.w800, spacing: -1),
    displayMedium: s(45, FontWeight.w800, spacing: -0.5),
    displaySmall: s(36, FontWeight.w800),
    headlineLarge: s(32, FontWeight.w800),
    headlineMedium: s(28, FontWeight.w700),
    headlineSmall: s(23, FontWeight.w700),
    titleLarge: s(21, FontWeight.w700),
    titleMedium: s(16, FontWeight.w700),
    titleSmall: s(14, FontWeight.w600),
    bodyLarge: s(16, FontWeight.w500),
    bodyMedium: s(14, FontWeight.w500),
    bodySmall: s(12.5, FontWeight.w500, color: p.textMuted),
    labelLarge: s(15, FontWeight.w700),
    labelMedium: s(13, FontWeight.w700),
    labelSmall: s(11.5, FontWeight.w700, color: p.textMuted),
  );
}


TextTheme _customTextTheme(AppPalette p) {
  // Native sans-serif rather than rounded display type. Flutter's Material
  // typography supplies the platform font; no proprietary font is copied.
  TextStyle s(double size, FontWeight weight, {Color? color, double spacing = 0}) =>
      TextStyle(
        fontSize: size,
        fontWeight: weight,
        letterSpacing: spacing,
        color: color ?? p.textStrong,
      );
  return TextTheme(
    displayLarge: s(52, FontWeight.w700, spacing: -1),
    displayMedium: s(40, FontWeight.w700, spacing: -0.5),
    displaySmall: s(32, FontWeight.w700, spacing: -0.5),
    headlineLarge: s(30, FontWeight.w700, spacing: -0.5),
    headlineMedium: s(24, FontWeight.w700, spacing: -0.3),
    headlineSmall: s(22, FontWeight.w600, spacing: -0.2),
    titleLarge: s(20, FontWeight.w600),
    titleMedium: s(16, FontWeight.w500),
    titleSmall: s(14, FontWeight.w600),
    bodyLarge: s(16, FontWeight.w400),
    bodyMedium: s(14, FontWeight.w400),
    bodySmall: s(12, FontWeight.w400, color: p.textMuted),
    labelLarge: s(14, FontWeight.w600),
    labelMedium: s(12, FontWeight.w500),
    labelSmall: s(11, FontWeight.w500),
  );
}
