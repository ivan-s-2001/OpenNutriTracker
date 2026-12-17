import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/styles/app_design.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/app_theme.dart';
import 'package:opennutritracker/core/styles/dimens.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance();
  final y = b.computeLuminance();
  return (math.max(x, y) + .05) / (math.min(x, y) + .05);
}

void main() {
  test('custom foregrounds meet AA against their intended surfaces', () {
    for (final p in [AppDesignTokens.custom.lightPalette, AppDesignTokens.custom.darkPalette]) {
      for (final bg in [p.canvas, p.surface, p.surfaceMuted]) {
        expect(contrast(p.textStrong, bg), greaterThanOrEqualTo(4.5));
        expect(contrast(p.textMuted, bg), greaterThanOrEqualTo(4.5));
      }
      expect(contrast(p.accent, p.onAccent), greaterThanOrEqualTo(4.5));
    }
  });

  test('original and custom use different radius tokens', () {
    expect(AppDesignTokens.original.radiusFor(Dimens.radiusM), Dimens.radiusM);
    expect(AppDesignTokens.custom.radiusFor(Dimens.radiusM), 12);
    expect(AppDesignTokens.custom.controlHeight, 48);
  });

  test('reference preset has independent hydration, blue actions and fixed macro roles', () {
    for (final p in [AppDesignTokens.custom.lightPalette, AppDesignTokens.custom.darkPalette]) {
      expect({p.protein, p.fat, p.carbs, p.water}.length, 4);
      for (final role in [p.accent, p.protein, p.fat, p.carbs, p.water]) {
        expect(contrast(role, p.surface), greaterThanOrEqualTo(4.5));
      }
      expect(contrast(p.accent, p.canvas), greaterThanOrEqualTo(4.5));
      final overridden = p.withAccent(Colors.indigo);
      expect(overridden.water, p.water);
      expect(overridden.protein, p.protein);
      expect(overridden.fat, p.fat);
      expect(overridden.carbs, p.carbs);
    }
    expect(AppDesignTokens.custom.lightPalette.accent, const Color(0xFF005FE0));
  });

  test('reference components have filled resting surfaces and accessible focus', () {
    final theme = buildAppTheme(
      AppDesignTokens.custom.lightPalette, variant: AppDesignVariant.custom,
    );
    expect(theme.cardTheme.elevation, 0);
    expect((theme.cardTheme.shape! as RoundedRectangleBorder).side, BorderSide.none);
    expect((theme.inputDecorationTheme.enabledBorder! as OutlineInputBorder).borderSide, BorderSide.none);
    expect((theme.inputDecorationTheme.focusedBorder! as OutlineInputBorder).borderSide.width, 2);
    expect(theme.chipTheme.side, BorderSide.none);
    expect(theme.progressIndicatorTheme.linearMinHeight, 6);
    expect(theme.filledButtonTheme.style!.shape!.resolve({}), isA<StadiumBorder>());
    expect(theme.textTheme.titleMedium!.fontWeight, FontWeight.w500);
  });

  testWidgets('the active palette includes the actual accent override', (tester) async {
    final palette = AppDesignTokens.custom.darkPalette.withAccent(Colors.indigo);
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(palette, variant: AppDesignVariant.custom),
      home: Builder(builder: (context) {
        expect(AppPalette.of(context).accent, Colors.indigo);
        expect(AppPalette.of(context).canvas, palette.canvas);
        expect(AppDesignTokens.of(context).variant, AppDesignVariant.custom);
        return const SizedBox();
      }),
    ));
  });
}
