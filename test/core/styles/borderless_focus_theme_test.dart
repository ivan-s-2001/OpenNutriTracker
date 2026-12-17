import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/styles/app_design.dart';
import 'package:opennutritracker/core/styles/app_theme.dart';

void main() {
  for (final variant in AppDesignVariant.values) {
    final tokens = AppDesignTokens(variant);
    for (final palette in [tokens.lightPalette, tokens.darkPalette]) {
      test('${variant.name} ${palette.brightness.name}: only focused inputs have outlines', () {
        final theme = buildAppTheme(palette, variant: variant);
        final input = theme.inputDecorationTheme;
        expect(input.border!.borderSide, BorderSide.none);
        expect(input.enabledBorder!.borderSide, BorderSide.none);
        expect(input.disabledBorder!.borderSide, BorderSide.none);
        expect(input.errorBorder!.borderSide, BorderSide.none);
        expect(input.focusedBorder!.borderSide, BorderSide(color: palette.accent, width: 2));
        expect(input.focusedErrorBorder!.borderSide, BorderSide(color: theme.colorScheme.error, width: 2));
        expect((theme.cardTheme.shape! as RoundedRectangleBorder).side, BorderSide.none);
        expect(theme.outlinedButtonTheme.style!.side!.resolve({}), BorderSide.none);
        expect(theme.chipTheme.side, BorderSide.none);
      });
    }
  }
}
