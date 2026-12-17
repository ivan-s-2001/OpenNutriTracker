import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/utils/energy_unit_provider.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/features/meal_detail/presentation/widgets/meal_detail_macro_nutrients.dart';
import 'package:opennutritracker/features/home/presentation/widgets/meal_nutrition_header.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:provider/provider.dart';

void main() {
  Future<void> pumpHeader(WidgetTester tester, {double? target = 748, bool showMacros = true}) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => EnergyUnitProvider(),
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [S.delegate],
          supportedLocales: S.supportedLocales,
          home: Scaffold(
            body: MealNutritionHeader(
              consumedKcal: 150,
              targetKcal: target,
              protein: 2,
              fat: 15,
              carbs: 5,
              showMacros: showMacros,
              trailing: const Icon(Icons.more_vert),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('energy and macros in protein, fat, carbs order', (tester) async {
    await pumpHeader(tester);
    final l10n = lookupS(const Locale('en'));
    final protein = find.text(l10n.proteinLabel);
    final fat = find.text(l10n.fatLabel);
    final carbs = find.text(l10n.carbsLabel);
    expect(tester.getTopLeft(protein).dx, lessThan(tester.getTopLeft(fat).dx));
    expect(tester.getTopLeft(fat).dx, lessThan(tester.getTopLeft(carbs).dx));
    expect(tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value,
        closeTo(150 / 748, 0.00001));
    expect(find.byIcon(Icons.more_vert), findsOneWidget);
    expect(find.byType(MealDetailMacroNutrients), findsNWidgets(3));
    final palette = AppPalette.of(tester.element(protein));
    for (final (label, amount, color) in [
      (l10n.proteinLabel, '2.0 g', palette.protein),
      (l10n.fatLabel, '15.0 g', palette.fat),
      (l10n.carbsLabel, '5.0 g', palette.carbs),
    ]) {
      final cell = find.widgetWithText(MealDetailMacroNutrients, label);
      final value = find.descendant(of: cell, matching: find.text(amount));
      expect(value, findsOneWidget);
      expect(tester.widget<Text>(value).style?.color, color);
    }
  });

  testWidgets('no target or disabled macros omits the corresponding elements', (tester) async {
    await pumpHeader(tester, target: null, showMacros: false);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text(lookupS(const Locale('en')).proteinLabel), findsNothing);
    expect(find.byKey(const ValueKey('meal-header-energy')), findsOneWidget);
  });
}
