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
    if (radius == Dimens.radiusXL) return 24;
    return radius;
  }

  BorderRadius get cardRadius => BorderRadius.circular(radiusFor(Dimens.radiusL));
  BorderRadius get controlRadius => BorderRadius.circular(radiusFor(Dimens.radiusM));
  double get sheetRadius => radiusFor(Dimens.radiusXL);
  double get controlHeight => isOriginal ? Dimens.minTouchTarget : 48;
  double get navigationHeight => isOriginal ? 72 : 68;
  OutlinedBorder get buttonShape => isOriginal
      ? const StadiumBorder()
      : RoundedRectangleBorder(borderRadius: controlRadius);

  @override
  AppDesignTokens copyWith({AppDesignVariant? variant}) =>
      AppDesignTokens(variant ?? this.variant);

  @override
  AppDesignTokens lerp(covariant AppDesignTokens? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

// Own visual direction: neutral cool surfaces, a reserved blue action colour,
// and separate, consistent nutrition roles. Both themes have their own
// contrast-tested foreground values; user accent overrides remain supported.
const _customLight = AppPalette(
  brightness: Brightness.light,
  canvas: Color(0xFFF5F6F8),
  surface: Color(0xFFFFFFFF),
  surfaceMuted: Color(0xFFEBEEF2),
  border: Color(0xFFDCE1E8),
  shadow: Colors.transparent,
  accent: Color(0xFF3955C6),
  onAccent: Colors.white,
  carbsColor: Color(0xFF99660A),
  fatColor: Color(0xFFB95240),
  proteinColor: Color(0xFF087C69),
  textStrong: Color(0xFF171A21),
  textMuted: Color(0xFF606773),
);

const _customDark = AppPalette(
  brightness: Brightness.dark,
  canvas: Color(0xFF141519),
  surface: Color(0xFF1C1F25),
  surfaceMuted: Color(0xFF272B33),
  border: Color(0xFF363B45),
  shadow: Colors.transparent,
  accent: Color(0xFFA6B6FF),
  onAccent: Color(0xFF171A21),
  carbsColor: Color(0xFFE8B45C),
  fatColor: Color(0xFFFF927B),
  proteinColor: Color(0xFF5ACDB2),
  textStrong: Color(0xFFF1F3F6),
  textMuted: Color(0xFFA9B0BD),
);
