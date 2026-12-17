import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/dimens.dart';

enum AppDesignVariant { original, custom }

/// Design presets share the same semantic roles, widgets and data. Nothing in
/// this file depends on a feature, a BLoC, a database or a network source.
@immutable
class AppDesignTokens extends ThemeExtension<AppDesignTokens> {
  final AppDesignVariant variant;
  const AppDesignTokens(this.variant);
  static const original = AppDesignTokens(AppDesignVariant.original);
  static const custom = AppDesignTokens(AppDesignVariant.custom);

  static AppDesignTokens of(BuildContext context) =>
      Theme.of(context).extension<AppDesignTokens>() ?? original;

  bool get isOriginal => variant == AppDesignVariant.original;
  AppPalette get lightPalette => isOriginal ? AppPalette.light : _customLight;
  AppPalette get darkPalette => isOriginal ? AppPalette.dark : _customDark;

  double radiusFor(double radius) {
    if (isOriginal) return radius;
    if (radius == Dimens.radiusS) return 8;
    if (radius == Dimens.radiusM) return 12;
    if (radius == Dimens.radiusL) return 16;
    if (radius == Dimens.radiusXL) return 20;
    return radius;
  }

  BorderRadius get cardRadius => BorderRadius.circular(radiusFor(Dimens.radiusL));
  BorderRadius get controlRadius => BorderRadius.circular(radiusFor(Dimens.radiusM));
  double get sheetRadius => radiusFor(Dimens.radiusXL);
  double get controlHeight => isOriginal ? Dimens.minTouchTarget : 48;
  double get navigationHeight => isOriginal ? 72 : 64;
  double get appBarHeight => 56;
  double get progressHeight => isOriginal ? 8 : 6;

  /// Today is the only tinted overview; ordinary screens use neutral canvas.
  Color todayTop(AppPalette palette) => !isOriginal && palette.brightness == Brightness.light
      ? const Color(0xFFE2F2FB) : palette.canvas;
  LinearGradient todayGradient(AppPalette palette) => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [todayTop(palette), palette.canvas, palette.canvas],
    stops: const [0, 0.78, 1],
  );
  OutlinedBorder get buttonShape => const StadiumBorder();

  @override
  AppDesignTokens copyWith({AppDesignVariant? variant}) =>
      AppDesignTokens(variant ?? this.variant);

  @override
  AppDesignTokens lerp(covariant AppDesignTokens? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

// MyFitnessPal Today-inspired visual direction, not proprietary brand tokens.
// A cool neutral canvas, white surfaces, blue actions and fixed macro roles.
// Text variants are darkened for contrast; user accent overrides still work.
const _customLight = AppPalette(
  brightness: Brightness.light,
  canvas: Color(0xFFECEBEF),
  surface: Color(0xFFFFFFFF),
  surfaceMuted: Color(0xFFE9E9ED),
  border: Color(0xFFD9E0E9),
  shadow: Colors.transparent,
  accent: Color(0xFF005FE0),
  onAccent: Colors.white,
  carbsColor: Color(0xFF007572),
  fatColor: Color(0xFF7825A5),
  proteinColor: Color(0xFF986009),
  carbsProgressColor: Color(0xFF25B5AC),
  fatProgressColor: Color(0xFF780A92),
  proteinProgressColor: Color(0xFFFFAD39),
  waterColor: Color(0xFF006FBF),
  textStrong: Color(0xFF111318),
  textMuted: Color(0xFF565C65),
);

const _customDark = AppPalette(
  brightness: Brightness.dark,
  canvas: Color(0xFF11151C),
  surface: Color(0xFF1C222C),
  surfaceMuted: Color(0xFF29313D),
  border: Color(0xFF394353),
  shadow: Colors.transparent,
  accent: Color(0xFF82B7FF),
  onAccent: Color(0xFF111318),
  carbsColor: Color(0xFF54D4C9),
  fatColor: Color(0xFFCF9BF5),
  proteinColor: Color(0xFFFFC56A),
  waterColor: Color(0xFF74C2FF),
  textStrong: Color(0xFFF1F3F6),
  textMuted: Color(0xFFB4BDCA),
);
