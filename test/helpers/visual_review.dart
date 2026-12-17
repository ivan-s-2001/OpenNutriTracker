import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/styles/app_design.dart';
import 'package:opennutritracker/core/styles/app_theme.dart';

const captureDesign = bool.fromEnvironment('CAPTURE_DESIGN');

/// The entire font-loading operation runs outside the fake test clock.
/// Creating Future.value in fake async and awaiting it in runAsync can
/// deadlock, preventing the screenshot job from ever reaching the renderer.
Future<void> loadVisualReviewFont(WidgetTester tester) async {
  await tester.runAsync(() async {
    final font = [
      '/usr/share/fonts/truetype/liberation2/LiberationSans-Regular.ttf',
      '/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf',
    ].map(File.new).firstWhere(
      (file) => file.existsSync(),
      orElse: () => throw StateError('Install fonts-liberation for visual review.'),
    );
    final loader = FontLoader('PreviewSans');
    loader.addFont(Future.value(ByteData.sublistView(await font.readAsBytes())));
    await loader.load();
    // Flutter's widget test engine uses Ahem even for icon families unless
    // they are registered. Use the actual bundled application icon fonts.
    final manifest = await rootBundle.loadString('FontManifest.json');
    final families = (jsonDecode(manifest) as List).cast<Map<String, dynamic>>();
    for (final family in families.where((f) =>
        f['family'] == 'MaterialIcons' || f['family'] == 'CustomIcons')) {
      final icons = FontLoader(family['family'] as String);
      for (final entry in (family['fonts'] as List)) {
        icons.addFont(rootBundle.load(entry['asset'] as String));
      }
      await icons.load();
    }
  });
}

/// Actual application theme, with a deterministic sans-serif only for the
/// Linux test renderer. This is not an Android/iOS device-font comparison.
ThemeData visualReviewTheme(bool dark) {
  final palette = dark ? AppDesignTokens.custom.darkPalette : AppDesignTokens.custom.lightPalette;
  final base = buildAppTheme(palette, variant: AppDesignVariant.custom);
  TextStyle? font(TextStyle? style) => style?.copyWith(fontFamily: 'PreviewSans');
  ButtonStyle? button(ButtonStyle? style) {
    if (style == null) return null;
    return style.copyWith(
      textStyle: WidgetStateProperty.resolveWith((states) => font(style.textStyle?.resolve(states))),
    );
  }
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: 'PreviewSans'),
    appBarTheme: base.appBarTheme.copyWith(titleTextStyle: font(base.appBarTheme.titleTextStyle)),
    filledButtonTheme: FilledButtonThemeData(style: button(base.filledButtonTheme.style)),
    textButtonTheme: TextButtonThemeData(style: button(base.textButtonTheme.style)),
    outlinedButtonTheme: OutlinedButtonThemeData(style: button(base.outlinedButtonTheme.style)),
  );
}
