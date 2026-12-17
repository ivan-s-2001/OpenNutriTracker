import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/presentation/widgets/form_section.dart';
import 'package:opennutritracker/core/styles/app_design.dart';
import 'package:opennutritracker/core/styles/app_theme.dart';
import 'package:opennutritracker/core/utils/energy_unit_provider.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_nutriments_entity.dart';
import 'package:opennutritracker/features/edit_meal/presentation/bloc/edit_meal_bloc.dart';
import 'package:opennutritracker/features/edit_meal/presentation/edit_meal_screen.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:provider/provider.dart';

class _Editor extends Fake implements EditMealBloc {
  @override
  EditMealState get state => const EditMealLoadedState();
  @override
  Stream<EditMealState> get stream => const Stream.empty();
  @override
  void add(EditMealEvent event) {}
  @override
  Future<void> setFormMode(CustomMealFormMode mode) async {}
}

const measuredProduct = MealEntity(
  code: 'measured', name: 'Тестовый продукт', brands: 'Бренд',
  url: null, mealQuantity: '400', mealUnit: 'g', servingQuantity: 50,
  servingUnit: 'g', servingSize: '50 g', source: MealSourceEntity.custom,
  nutriments: MealNutrimentsEntity(
    energyKcal100: 200, carbohydrates100: 20, fat100: 8,
    proteins100: 12, sugars100: null, saturatedFat100: null, fiber100: null,
  ),
);

void main() {
  tearDown(() async => GetIt.instance.reset());

  Future<void> pumpEditor(WidgetTester tester, MealEntity meal, {
    Size size = const Size(390, 844), double scale = 1,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    GetIt.instance.registerSingleton<EditMealBloc>(_Editor());
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => EnergyUnitProvider(),
      child: MaterialApp(
        locale: const Locale('ru'),
        theme: buildAppTheme(AppDesignTokens.custom.lightPalette, variant: AppDesignVariant.custom),
        localizationsDelegates: const [
          S.delegate, GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: S.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        onGenerateRoute: (_) => MaterialPageRoute(
          settings: RouteSettings(arguments: EditMealScreenArguments(
            DateTime(2026, 12, 17), meal, IntakeTypeEntity.breakfast, false,
          )),
          builder: (_) => const EditMealScreen(),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('measured existing product cannot be reinterpreted as a simple serving', (tester) async {
    await pumpEditor(tester, measuredProduct);
    expect(find.bySemanticsIdentifier('edit-meal-mode-toggle'), findsNothing);
    final list = find.byType(ListView);
    final save = find.bySemanticsIdentifier('edit-meal-save');
    expect(save, findsOneWidget);
    expect(tester.getRect(list).bottom, lessThan(tester.getRect(save).top));
    await tester.scrollUntilVisible(find.bySemanticsIdentifier('edit-meal-unit-selector'), 200,
      scrollable: find.descendant(of: list, matching: find.byType(Scrollable)).first);
    expect(find.bySemanticsIdentifier('edit-meal-unit-selector'), findsOneWidget);
    final fields = tester.widgetList<TextFormField>(find.byType(TextFormField));
    expect(fields.map((f) => f.controller?.text), contains('400'));
    expect(fields.map((f) => f.controller?.text), contains('50.0'));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('new product keeps simple mode and one shared nutrition section', (tester) async {
    await pumpEditor(tester, MealEntity.empty());
    expect(find.bySemanticsIdentifier('edit-meal-mode-toggle'), findsOneWidget);
    final nutrition = find.byKey(const ValueKey('edit-meal-nutrition'));
    await tester.scrollUntilVisible(nutrition, 200,
      scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
    expect(find.descendant(of: nutrition, matching: find.byType(TextFormField)), findsNWidgets(4));
    expect(find.bySemanticsIdentifier('edit-meal-save'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('shared field layout stacks at narrow accessible sizes', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final fields = ResponsiveFormFields(
      minFieldWidth: 100,
      children: [
        for (int i = 0; i < 3; i++)
          TextFormField(key: ValueKey(i), decoration: InputDecoration(labelText: 'Поле $i')),
      ],
    );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
        child: FormSection(children: [fields]),
      )),
    ));
    expect(tester.getTopLeft(find.byKey(const ValueKey(1))).dy,
      greaterThan(tester.getTopLeft(find.byKey(const ValueKey(0))).dy));
    expect(tester.takeException(), isNull);
  });
}
