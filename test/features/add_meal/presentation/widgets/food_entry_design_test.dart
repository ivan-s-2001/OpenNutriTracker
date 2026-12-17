import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/styles/app_design.dart';
import 'package:opennutritracker/core/styles/app_theme.dart';
import 'package:opennutritracker/features/add_meal/presentation/widgets/add_food_methods.dart';
import 'package:opennutritracker/features/add_meal/presentation/widgets/meal_search_bar.dart';
import 'package:opennutritracker/generated/l10n.dart';

Widget wrap(Widget child, {bool dark = false, double scale = 1}) {
  final palette = dark ? AppDesignTokens.custom.darkPalette : AppDesignTokens.custom.lightPalette;
  return MaterialApp(
    locale: const Locale('ru'),
    theme: buildAppTheme(palette, variant: AppDesignVariant.custom),
    localizationsDelegates: const [
      S.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: S.supportedLocales,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
      child: child!,
    ),
    home: Scaffold(body: SingleChildScrollView(child: Padding(
      padding: const EdgeInsets.all(16),
      child: child,
    ))),
  );
}

void main() {
  testWidgets('one search field preserves typing, explicit submit, clear and scan', (tester) async {
    final query = ValueNotifier<String>('');
    final changes = <String>[];
    final submissions = <String>[];
    var scans = 0;
    await tester.pumpWidget(wrap(MealSearchBar(
      searchStringListener: query,
      onSearchChanged: changes.add,
      onSearchSubmit: submissions.add,
      onBarcodePressed: () => scans++,
    )));
    await tester.enterText(find.byType(TextField), 'молоко');
    await tester.pumpAndSettle();
    expect(query.value, 'молоко');
    expect(changes.last, 'молоко');
    await tester.tap(find.bySemanticsIdentifier('meal-search-submit'));
    await tester.pumpAndSettle();
    expect(submissions, ['молоко']);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(query.value, '');
    expect(changes.last, '');
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '');
    await tester.tap(find.bySemanticsIdentifier('meal-search-barcode'));
    expect(scans, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    query.dispose();
  });

  for (final dark in [false, true]) {
    testWidgets('entry methods have equal height and no outlines, dark=$dark', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var tapped = '';
      await tester.pumpWidget(wrap(AddFoodMethodTiles(
        onBarcodePressed: () => tapped = 'barcode',
        onSnapMealPressed: () => tapped = 'photo',
        onDescribePressed: () => tapped = 'describe',
        describeOpen: true,
      ), dark: dark));
      await tester.pumpAndSettle();
      final scan = find.bySemanticsIdentifier('add-meal-method-barcode');
      final photo = find.bySemanticsIdentifier('add-meal-method-photo');
      final describe = find.bySemanticsIdentifier('add-meal-method-describe');
      expect(tester.getSize(scan).height, closeTo(tester.getSize(photo).height, 1));
      expect(tester.getSize(scan).height, closeTo(tester.getSize(describe).height, 1));
      expect(tester.getSize(scan).height, greaterThanOrEqualTo(48));
      for (final method in [scan, photo, describe]) {
        final material = tester.widget<Material>(find.descendant(
          of: method, matching: find.byType(Material),
        ).first);
        expect((material.shape! as RoundedRectangleBorder).side, BorderSide.none);
      }
      await tester.tap(scan);
      expect(tapped, 'barcode');
      await tester.tap(photo);
      expect(tapped, 'photo');
      await tester.tap(describe);
      expect(tapped, 'describe');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('AI-hidden mode keeps barcode and description without photo', (tester) async {
    await tester.pumpWidget(wrap(AddFoodMethodTiles(
      onBarcodePressed: () {},
      onSnapMealPressed: () {},
      onDescribePressed: () {},
      describeOpen: false,
      showAi: false,
    )));
    expect(find.bySemanticsIdentifier('add-meal-method-photo'), findsNothing);
    expect(find.bySemanticsIdentifier('add-meal-method-barcode'), findsOneWidget);
    expect(find.bySemanticsIdentifier('add-meal-method-describe'), findsOneWidget);
    expect(find.text('AI'), findsNothing);
  });
}
