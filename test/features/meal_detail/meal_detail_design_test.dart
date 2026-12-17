import 'dart:async';

import '../../helpers/visual_review.dart';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:opennutritracker/core/domain/entity/app_theme_entity.dart';
import 'package:opennutritracker/core/domain/entity/config_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/styles/app_design.dart';
import 'package:opennutritracker/core/styles/app_theme.dart';
import 'package:opennutritracker/core/utils/energy_unit_provider.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_nutriments_entity.dart';
import 'package:opennutritracker/features/add_meal/presentation/bloc/favourite_toggle_bloc.dart';
import 'package:opennutritracker/features/meal_detail/meal_detail_screen.dart';
import 'package:opennutritracker/features/meal_detail/presentation/bloc/meal_detail_bloc.dart';
import 'package:opennutritracker/features/meal_detail/presentation/widgets/meal_detail_bottom_sheet.dart';
import 'package:opennutritracker/features/meal_detail/presentation/widgets/meal_detail_macro_nutrients.dart';
import 'package:opennutritracker/features/meal_detail/util/meal_quantity_converter.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:provider/provider.dart';

const food = MealEntity(
  code: 'fixture',
  name: 'Овсяная каша с ягодами',
  brands: 'Тестовый продукт',
  url: null,
  mealQuantity: '400',
  mealUnit: 'g',
  servingQuantity: 50,
  servingUnit: 'g',
  servingSize: '50 g',
  nutriments: MealNutrimentsEntity(
    energyKcal100: 124,
    carbohydrates100: 20,
    fat100: 4.2,
    proteins100: 2.4,
    sugars100: null,
    saturatedFat100: null,
    fiber100: null,
  ),
  source: MealSourceEntity.custom,
);

class _Config extends Fake implements GetConfigUsecase {
  @override
  Future<ConfigEntity> getConfig() async =>
      ConfigEntity(true, true, false, AppThemeEntity.system);
}

class _Favourite extends Fake implements FavouriteToggleBloc {
  @override
  FavouriteToggleState get state => const FavouriteToggleState();
  @override
  Stream<FavouriteToggleState> get stream => const Stream.empty();
  @override
  void add(FavouriteToggleEvent event) {}
  @override
  Future<void> close() async {}
}

class _Detail extends Fake implements MealDetailBloc {
  final _changes = StreamController<MealDetailState>.broadcast();
  MealDetailState _state = MealDetailInitial(
    totalQuantityConverted: '100',
    selectedUnit: UnitDropdownItem.g.toString(),
    dayKcalConsumed: 600,
    dayKcalGoal: 2000,
  );

  @override
  MealDetailState get state => _state;
  @override
  Stream<MealDetailState> get stream => _changes.stream;

  @override
  void add(MealDetailEvent event) {
    if (event is! UpdateKcalEvent) return;
    final raw = event.totalQuantity ?? _state.totalQuantityConverted;
    final quantity = double.tryParse(raw.replaceAll(',', '.'));
    if (quantity == null) return;
    final unit = event.selectedUnit ?? _state.selectedUnit;
    final base = convertQuantityToBaseUnit(quantity, unit, event.meal);
    _state = _state.copyWith(
      totalQuantityConverted: base.toString(),
      selectedUnit: unit,
      totalKcal: base * 1.24,
      totalCarbs: base * 0.2,
      totalFat: base * 0.042,
      totalProtein: base * 0.024,
    );
    _changes.add(_state);
  }

  @override
  Future<void> close() => _changes.close();
}

void main() {
  final locator = GetIt.instance;
  late _Detail detail;

  tearDown(() async {
    await detail.close();
    await locator.reset();
  });

  Future<void> pumpDetail(WidgetTester tester, {
    Size size = const Size(360, 800),
    double scale = 1,
    bool dark = false,
    bool capture = false,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    detail = _Detail();
    locator
      ..registerSingleton<GetConfigUsecase>(_Config())
      ..registerSingleton<MealDetailBloc>(detail)
      ..registerFactory<FavouriteToggleBloc>(_Favourite.new);
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => EnergyUnitProvider(),
      child: MaterialApp(
        locale: const Locale('ru'),
        theme: capture ? visualReviewTheme(dark) : buildAppTheme(
          dark ? AppDesignTokens.custom.darkPalette : AppDesignTokens.custom.lightPalette,
          variant: AppDesignVariant.custom,
        ),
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
        onGenerateRoute: (_) => MaterialPageRoute(
          settings: RouteSettings(arguments: MealDetailScreenArguments(
            food, IntakeTypeEntity.breakfast, DateTime(2026, 12, 17), false,
          )),
          builder: (_) => capture
              ? const RepaintBoundary(key: ValueKey('product-visual-preview'), child: MealDetailScreen())
              : const MealDetailScreen(),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('portion precedes nutrition in one scroll area and actions stay fixed', (tester) async {
    await pumpDetail(tester);
    final summary = find.byKey(const ValueKey('meal-detail-summary'));
    final editor = find.byKey(const ValueKey('meal-detail-editor-scroll'));
    final amount = find.byKey(const ValueKey('meal-detail-base-amount'));
    final viewport = find.byKey(const ValueKey('meal-detail-content-scroll'));
    final portion = find.byKey(const ValueKey('meal-detail-portion'));
    final identity = find.byKey(const ValueKey('meal-detail-identity'));
    final s = S.of(tester.element(summary));
    expect(find.byType(MealDetailBottomSheet), findsOneWidget);
    expect(tester.getRect(viewport).bottom, lessThanOrEqualTo(tester.getRect(editor).top));
    expect(tester.getRect(identity).bottom, lessThan(tester.getRect(portion).top));
    expect(tester.getRect(portion).bottom, lessThan(tester.getRect(summary).top));
    expect(tester.widget<Text>(amount).data, '50 ${s.gramUnit}');
    expect(find.descendant(of: summary, matching: find.text('62 ${s.kcalLabel}')), findsOneWidget);
    expect(find.descendant(of: summary, matching: find.text('1.2 ${s.gramUnit}', findRichText: true)), findsOneWidget);
    final initialTop = tester.getTopLeft(summary).dy;
    await tester.enterText(find.byType(TextFormField), '2');
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(amount).data, '100 ${s.gramUnit}');
    expect(find.descendant(of: summary, matching: find.text('124 ${s.kcalLabel}')), findsOneWidget);
    expect(tester.getTopLeft(summary).dy, closeTo(initialTop, 1));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('invalid quantity disables add until a valid amount is restored', (tester) async {
    await pumpDetail(tester);
    final field = find.byType(TextFormField);
    final action = find.descendant(
      of: find.bySemanticsIdentifier('meal-detail-add'),
      matching: find.byWidgetPredicate((widget) => widget is FilledButton),
    );
    bool enabled() => tester.widget<FilledButton>(action).onPressed != null;
    expect(enabled(), isTrue);
    for (final invalid in ['', '0', '10001']) {
      await tester.enterText(field, invalid);
      await tester.pumpAndSettle();
      expect(enabled(), isFalse, reason: 'quantity: $invalid');
    }
    await tester.enterText(field, '1.5');
    await tester.pumpAndSettle();
    expect(enabled(), isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('short dark viewport with large text remains scrollable', (tester) async {
    await pumpDetail(tester, size: const Size(320, 600), scale: 1.6, dark: true);
    final editor = find.byKey(const ValueKey('meal-detail-editor-scroll'));
    final viewport = find.byKey(const ValueKey('meal-detail-content-scroll'));
    final scroll = find.descendant(of: viewport, matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.byKey(const ValueKey('meal-detail-summary')), 100, scrollable: scroll);
    expect(find.byType(MealDetailMacroNutrients), findsNWidgets(3));
    expect(tester.getRect(viewport).bottom, lessThanOrEqualTo(tester.getRect(editor).top));
    await tester.ensureVisible(find.bySemanticsIdentifier('meal-detail-add'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  if (captureDesign)
    for (final dark in [false, true])
      testWidgets('export product reference frame dark=$dark', (tester) async {
        await loadVisualReviewFont(tester);
        await pumpDetail(tester, size: const Size(390, 844), dark: dark, capture: true);
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byKey(const ValueKey('product-visual-preview')),
          matchesGoldenFile('visual/product-${dark ? 'dark' : 'light'}.png'),
        );
        await tester.pumpWidget(const SizedBox());
      });

}
