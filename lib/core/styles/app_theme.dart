import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/dimens.dart';

import 'package:opennutritracker/core/styles/app_design.dart';
import 'package:opennutritracker/core/styles/typography.dart';

export 'package:opennutritracker/core/styles/typography.dart' show appTextTheme;

/// Builds the friendly-flat [ThemeData] for a palette. Component themes carry
/// the rounded shapes and flat surfaces so the look propagates app-wide; depth
/// lives in the [AppCard] widget rather than in heavy elevation here.
ThemeData buildAppTheme(
  AppPalette p, {
  AppDesignVariant variant = AppDesignVariant.original,
}) {
  final design = AppDesignTokens(variant);
  final scheme = p.colorScheme;
  final text = appTextTheme(p, variant: variant);
  final buttonShape = design.buttonShape;
  return ThemeData(
    useMaterial3: true,
    extensions: [ActiveAppPalette(p), design],
    colorScheme: scheme,
    scaffoldBackgroundColor: p.canvas,
    textTheme: text,
    splashFactory: kIsWeb ? InkRipple.splashFactory : InkSparkle.splashFactory,
    cardTheme: CardThemeData(
      color: p.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: design.cardRadius,
        side: BorderSide.none,
      ),
      margin: EdgeInsets.zero,
    ),
    appBarTheme: AppBarThemeData(
      backgroundColor: p.canvas,
      surfaceTintColor: Colors.transparent,
      foregroundColor: p.textStrong,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: design.isOriginal ? text.headlineSmall : text.headlineMedium,
      toolbarHeight: design.appBarHeight,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.surface,
      indicatorColor: design.isOriginal ? p.accent.withValues(alpha: 0.16) : Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
        color: states.contains(WidgetState.selected) ? p.accent : p.textMuted,
        size: 24,
      )),
      labelTextStyle: WidgetStateProperty.resolveWith((states) => text.labelMedium?.copyWith(
        color: states.contains(WidgetState.selected) ? p.accent : p.textMuted,
      )),
      elevation: 0,
      height: design.navigationHeight,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      indicatorShape: buttonShape,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: p.accent,
      foregroundColor: p.onAccent,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      shape: design.isOriginal ? RoundedRectangleBorder(borderRadius: design.controlRadius) : const StadiumBorder(),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: p.accent,
      linearTrackColor: p.surfaceMuted,
      circularTrackColor: p.surfaceMuted,
      linearMinHeight: design.progressHeight,
      borderRadius: BorderRadius.circular(design.progressHeight / 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.accent,
        foregroundColor: p.onAccent,
        minimumSize: Size(64, design.controlHeight),
        shape: buttonShape,
        textStyle: text.labelLarge,
        elevation: 0,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.accent,
        textStyle: text.labelLarge,
        shape: buttonShape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: p.surfaceMuted,
        foregroundColor: p.accent,
        side: BorderSide.none,
        shape: buttonShape,
        minimumSize: Size(64, design.controlHeight),
        textStyle: text.labelLarge,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: WidgetStateColor.resolveWith((states) {
        if (states.contains(WidgetState.error)) {
          return Color.alphaBlend(scheme.error.withValues(alpha: 0.12), p.surfaceMuted);
        }
        if (states.contains(WidgetState.focused)) {
          return Color.alphaBlend(p.accent.withValues(alpha: 0.10), p.surfaceMuted);
        }
        return p.surfaceMuted;
      }),
      contentPadding: const EdgeInsets.symmetric(horizontal: Dimens.spacing16, vertical: Dimens.spacing12),
      border: OutlineInputBorder(borderRadius: design.controlRadius, borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: design.controlRadius, borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: design.controlRadius,
        borderSide: BorderSide(color: p.accent, width: 2),
      ),
      disabledBorder: OutlineInputBorder(borderRadius: design.controlRadius, borderSide: BorderSide.none),
      errorBorder: OutlineInputBorder(borderRadius: design.controlRadius, borderSide: BorderSide.none),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: design.controlRadius,
        borderSide: BorderSide(color: scheme.error, width: 2),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: buttonShape,
      backgroundColor: p.surfaceMuted,
      side: BorderSide.none,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: design.cardRadius),
    ),
    // Filled track and contrasting thumb replace the outline. The thumb
    // position still provides a non-colour cue for the selected state.
    switchTheme: SwitchThemeData(
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      trackOutlineWidth: const WidgetStatePropertyAll(0),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? p.textMuted.withValues(alpha: 0.24)
            : states.contains(WidgetState.selected) ? p.accent : p.textMuted,
      ),
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? p.surfaceMuted
            : states.contains(WidgetState.selected)
                ? p.onAccent
                : AppPalette.readableOn(p.textMuted),
      ),
    ),
    // The chosen segment in the accent with its on-colour, so the choice
    // shows without the check mark (WCAG 1.4.11); `secondaryContainer`, its
    // default, is about 1.1:1 against the rest.
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        side: const WidgetStatePropertyAll(BorderSide.none),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? p.surfaceMuted.withValues(alpha: 0.5)
              : states.contains(WidgetState.selected) ? scheme.primary : p.surfaceMuted,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? scheme.onPrimary : null,
        ),
        iconColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? scheme.onPrimary : null,
        ),
      ),
    ),
    listTileTheme: ListTileThemeData(shape: RoundedRectangleBorder(borderRadius: design.controlRadius)),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(design.sheetRadius)),
      ),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.fuchsia: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      },
    ),
  );
}
