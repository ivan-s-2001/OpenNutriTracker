import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:opennutritracker/core/domain/entity/kcal_goal_breakdown_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_kcal_goal_breakdown_usecase.dart';
import 'package:opennutritracker/core/utils/energy_unit_provider.dart';
import 'package:opennutritracker/core/styles/app_design.dart';
import 'package:opennutritracker/core/styles/app_theme.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/home/presentation/widgets/dashboard_widget.dart';
import 'package:opennutritracker/features/settings/presentation/widgets/kcal_goal_info_screen.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/features/home/presentation/widgets/log_water_dialog.dart';
import 'package:provider/provider.dart';

import '../../../../fixture/user_entity_fixtures.dart';

class _FakeBreakdownUsecase extends Fake implements GetKcalGoalBreakdownUsecase {
  final KcalGoalBreakdownEntity breakdown;

  _FakeBreakdownUsecase(this.breakdown);

  @override
  Future<KcalGoalBreakdownEntity> getBreakdown() async => breakdown;
}

Widget _wrap(Widget child, {Locale locale = const Locale('en'), double scale = 1, ThemeData? theme}) {
  return ChangeNotifierProvider(
    create: (_) => EnergyUnitProvider(usesKilojoules: false),
    child: MaterialApp(
      locale: locale,
      theme: theme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: S.supportedLocales,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

void main() {
  setUp(() {
    // The gauge navigates to KcalGoalInfoScreen, which pulls its usecase
    // from the locator when none is injected.
    locator.registerSingleton<GetKcalGoalBreakdownUsecase>(
      _FakeBreakdownUsecase(KcalGoalBreakdownEntity.compute(
        user: UserEntityFixtures.youngSedentaryMaleWantingToMaintainWeight,
        totalKcalActivities: 0,
      )),
    );
  });

  tearDown(() {
    GetIt.instance.reset();
  });

  DashboardWidget dashboardWidget({required double totalKcalLeft, int? waterMl = 750}) {
    return DashboardWidget(
      totalKcalSupplied: 2500 - totalKcalLeft,
      waterMl: waterMl,
      waterGoalMl: waterMl == null ? null : 2000,
      totalKcalDaily: 2500,
      totalKcalLeft: totalKcalLeft,
      totalCarbsIntake: 100,
      totalFatsIntake: 30,
      totalProteinsIntake: 60,
      totalCarbsGoal: 375,
      totalFatsGoal: 69,
      totalProteinsGoal: 93,
    );
  }

  testWidgets(
    'kcal gauge uses the error color when intake exceeds the daily goal',
    (tester) async {
      await tester.pumpWidget(_wrap(dashboardWidget(totalKcalLeft: -300)));
      await tester.pumpAndSettle();

      final gauge = tester.widget<LinearProgressIndicator>(
        find.byKey(const ValueKey('nutrition-energy-progress')),
      );
      expect(gauge.color, ThemeData().colorScheme.error);
      expect(gauge.value, 1.0);
    },
  );

  testWidgets(
    'kcal gauge exposes a semantic tap action that opens the goal screen '
    '(regression: excludeSemantics stripped the GestureDetector tap, so '
    'screen readers announced a button that could not be activated)',
    (tester) async {
      final semanticsHandle = tester.ensureSemantics();
      await tester.binding.setSurfaceSize(const Size(500, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(_wrap(dashboardWidget(totalKcalLeft: 1900)));
      await tester.pumpAndSettle();

      final gauge = tester.widget<LinearProgressIndicator>(
        find.byKey(const ValueKey('nutrition-energy-progress')),
      );
      expect(gauge.value, closeTo(600 / 2500, 0.0001));

      final gaugeFinder = find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.identifier == 'home-kcal-gauge',
      );
      expect(gaugeFinder, findsOneWidget);

      final node = tester.getSemantics(gaugeFinder);
      expect(
        node.getSemanticsData().hasAction(SemanticsAction.tap),
        isTrue,
        reason: 'excludeSemantics drops the GestureDetector\'s tap action, '
            'so the Semantics node must register its own onTap',
      );

      // Activate the node the way TalkBack/VoiceOver do — via the semantic
      // action, not a pointer tap.
      node.owner!.performAction(node.id, SemanticsAction.tap);
      await tester.pumpAndSettle();

      expect(find.byType(KcalGoalInfoScreen), findsOneWidget);

      semanticsHandle.dispose();
    },
  );
  testWidgets('water is part of the compact summary and opens the existing editor', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_wrap(dashboardWidget(totalKcalLeft: 1900)));
    await tester.pumpAndSettle();
    expect(find.text('750'), findsOneWidget);
    expect(find.text('/2000 ml'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    final ring = tester.widget<CircularProgressIndicator>(find.byKey(const ValueKey('water-progress')));
    expect(ring.value, closeTo(750 / 2000, 0.0001));
    expect(tester.getCenter(find.byKey(const ValueKey('water-progress'))).dx,
        greaterThan(tester.getCenter(find.byKey(const ValueKey('meal-header-energy'))).dx));
    expect(find.text('60 g / 93', findRichText: true), findsWidgets);
    expect(find.bySemanticsIdentifier('home-water-chip'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.bySemanticsIdentifier('home-water-chip'));
    await tester.pumpAndSettle();
    expect(find.byType(LogWaterDialog), findsOneWidget);
  });

  testWidgets('unknown historical water is not editable', (tester) async {
    await tester.pumpWidget(_wrap(dashboardWidget(totalKcalLeft: 1900, waterMl: null)));
    await tester.pumpAndSettle();
    expect(find.text('—'), findsOneWidget);
    await tester.tap(find.bySemanticsIdentifier('home-water-chip'));
    await tester.pumpAndSettle();
    expect(find.byType(LogWaterDialog), findsNothing);
  });

  for (final width in [320.0, 360.0, 390.0]) {
    testWidgets('Russian daily header stays compact at ${width.toInt()} dp', (tester) async {
      await tester.binding.setSurfaceSize(Size(width, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(_wrap(
        dashboardWidget(totalKcalLeft: 1900),
        locale: const Locale('ru'),
      ));
      await tester.pumpAndSettle();
      final energy = tester.getRect(find.byKey(const ValueKey('meal-header-energy')));
      final ring = tester.getRect(find.byKey(const ValueKey('water-progress')));
      final protein = tester.getRect(find.text('60 г / 93', findRichText: true).first);
      final fat = tester.getRect(find.text('30 г / 69', findRichText: true).first);
      final carbs = tester.getRect(find.text('100 г / 375', findRichText: true).first);
      expect(energy.right, lessThan(ring.left));
      expect(protein.top, greaterThan(ring.bottom));
      expect(protein.top, closeTo(fat.top, 1));
      expect(fat.top, closeTo(carbs.top, 1));
      expect(protein.left, lessThan(fat.left));
      expect(fat.left, lessThan(carbs.left));
      expect(find.byType(LinearProgressIndicator), findsNWidgets(4));
      expect(tester.getSize(find.byType(DashboardWidget)).height, lessThan(200));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('large text can reflow without overflow', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_wrap(
      dashboardWidget(totalKcalLeft: 1900),
      locale: const Locale('ru'),
      scale: 2,
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  for (final dark in [false, true]) {
    testWidgets('active reference theme preserves daily indicators in ${dark ? 'dark' : 'light'} mode', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final palette = dark ? AppDesignTokens.custom.darkPalette : AppDesignTokens.custom.lightPalette;
      await tester.pumpWidget(_wrap(
        dashboardWidget(totalKcalLeft: 1900),
        locale: const Locale('ru'),
        theme: buildAppTheme(palette, variant: AppDesignVariant.custom),
      ));
      await tester.pumpAndSettle();
      expect(tester.widget<LinearProgressIndicator>(find.byKey(const ValueKey('nutrition-energy-progress'))).color, palette.accent);
      expect(tester.widget<CircularProgressIndicator>(find.byKey(const ValueKey('water-progress'))).color, palette.water);
      expect(find.byType(LinearProgressIndicator), findsNWidgets(4));
      final fills = tester.widgetList<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).map((bar) => bar.color).toSet();
      expect(fills, containsAll([palette.accent, palette.proteinProgress, palette.fatProgress, palette.carbsProgress]));
      expect(tester.getSize(find.byType(DashboardWidget)).height, lessThan(200));
      expect(tester.takeException(), isNull);
    });
  }

}
