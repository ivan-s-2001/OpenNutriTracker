import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/app_design.dart';
import 'package:opennutritracker/core/styles/app_theme.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_nutriments_entity.dart';
import 'package:opennutritracker/features/home/food_screen.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:opennutritracker/core/domain/entity/app_theme_entity.dart';
import 'package:opennutritracker/core/domain/entity/config_entity.dart';
import 'package:opennutritracker/core/domain/entity/tracked_day_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_intake_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/get_tracked_day_usecase.dart';
import 'package:opennutritracker/core/utils/calc/day_boundary_calc.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/features/add_meal/presentation/add_meal_screen.dart';
import 'package:opennutritracker/features/add_meal/presentation/add_meal_type.dart';
import 'package:opennutritracker/features/home/presentation/screens/home_meal_screen.dart';
import 'package:opennutritracker/features/home/presentation/widgets/intake_vertical_list.dart';
import 'package:opennutritracker/features/home/presentation/widgets/meal_summary_card.dart';
import 'package:opennutritracker/features/activity_detail/presentation/bloc/activity_detail_bloc.dart';
import 'package:opennutritracker/features/home/home_page.dart';
import 'package:opennutritracker/core/domain/usecase/import_workouts_usecase.dart';
import 'package:opennutritracker/core/utils/energy_unit_provider.dart';
import 'package:opennutritracker/features/fasting/presentation/bloc/fasting_bloc.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:provider/provider.dart';
import '../../helpers/home_loaded_fixture.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/calendar_day_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/diary_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/widgets/diary_table_calendar.dart';
import 'package:opennutritracker/features/meal_detail/presentation/bloc/meal_detail_bloc.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:table_calendar/table_calendar.dart';

/// #1360: the Diary's "today" is the logical day.
///
/// With "Day starts at" 22:00 and the clock at 20:40 on the 11th, food
/// logged now is filed under the 10th and Home counts it there. The Diary
/// opened on the 11th, with the today marker on it, and so showed an
/// empty day.

final _now = DateTime(2026, 10, 11, 20, 40);
final _logicalToday = DateTime(2026, 10, 10);
final _calendarToday = DateTime(2026, 10, 11);

class _Config extends Fake implements GetConfigUsecase {
  int dayStartOffsetHours = 22;

  @override
  Future<ConfigEntity> getConfig() async => ConfigEntity(
    true,
    true,
    false,
    AppThemeEntity.system,
    dayStartOffsetHours: dayStartOffsetHours,
  );
}

class _NoIntakes extends Fake implements GetIntakeUsecase {
  @override
  Future<Set<String>> getDayKeysWithIntakes(int offsetTotalMinutes) async =>
      {};
}

class _NoTrackedDays extends Fake implements GetTrackedDayUsecase {
  @override
  Future<List<TrackedDayEntity>> getTrackedDaysByRange(
    DateTime start,
    DateTime end,
  ) async => [];
}

/// Records which days the page asks for; the day view itself stays on
/// its loading state, which is all these tests need.
class _RecordingCalendarDayBloc extends Fake implements CalendarDayBloc {
  final List<DateTime> loadedDays = [];
  CalendarDayState _state = CalendarDayInitial();

  @override
  CalendarDayState get state => _state;

  @override
  Stream<CalendarDayState> get stream => const Stream.empty();

  @override
  void add(CalendarDayEvent event) {
    if (event is LoadCalendarDayEvent) loadedDays.add(event.day);
    _state = CalendarDayLoading();
  }
}

class _FakeMealDetailBloc extends Fake implements MealDetailBloc {}

class _FakeActivityDetailBloc extends Fake implements ActivityDetailBloc {}

class _NoWorkouts extends Fake implements ImportWorkoutsUsecase {
  @override
  Future<int> importIfDue() async => 0;
}

class _IdleFasting extends Fake implements FastingBloc {
  @override
  FastingState get state => const FastingIdle();
  @override
  Stream<FastingState> get stream => const Stream.empty();
  @override
  void add(FastingEvent event) {}
  @override
  Future<void> close() async {}
}

void main() {
  final locator = GetIt.instance;
  late _Config config;
  late DiaryBloc diaryBloc;
  late _RecordingCalendarDayBloc calendarDayBloc;
  late TestHomeBloc homeBloc;

  setUp(() {
    DayBoundaryCalc.clock = () => _now;
  });

  tearDown(() async {
    DayBoundaryCalc.clock = DateTime.now;
    await diaryBloc.close();
    await homeBloc.close();
    await locator.reset();
  });

  // The day view shows a spinner while it loads, so pumpAndSettle would
  // never return; a few frames let the bloc's async load land.
  Future<void> pumpFrames(WidgetTester tester) async {
    for (var i = 0; i < 16; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> pumpDiary(WidgetTester tester, {ThemeData? theme, bool capture = false, List<IntakeEntity> breakfast = const []}) async {
    // Built inside the test body, not in setUp: a bloc made outside the
    // test's fake-async zone resolves its futures on the real clock, and
    // pump() never sees its load finish.
    config = _Config();
    diaryBloc = DiaryBloc(_NoTrackedDays(), config, _NoIntakes());
    calendarDayBloc = _RecordingCalendarDayBloc();
    homeBloc = TestHomeBloc(_logicalToday, homeFixture(breakfast: breakfast));
    DateTime? picked;
    locator
      ..registerSingleton<HomeBloc>(homeBloc)
      ..registerSingleton<GetConfigUsecase>(config)
      ..registerSingleton<ImportWorkoutsUsecase>(_NoWorkouts())
      ..registerFactory<FastingBloc>(_IdleFasting.new)
      ..registerSingleton<DiaryBloc>(diaryBloc)
      ..registerSingleton<CalendarDayBloc>(calendarDayBloc)
      ..registerSingleton<MealDetailBloc>(_FakeMealDetailBloc())
      ..registerSingleton<ActivityDetailBloc>(_FakeActivityDetailBloc());
    await tester.pumpWidget(
      ChangeNotifierProvider<EnergyUnitProvider>(
        create: (_) => EnergyUnitProvider(),
        child: MaterialApp(
          theme: theme,
          locale: capture ? const Locale('ru') : null,
          localizationsDelegates: const [
            S.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: S.supportedLocales,
          routes: {
            NavigationOptions.addMealRoute: (_) => const Scaffold(body: Text('Add meal route')),
          },
          home: capture ? const RepaintBoundary(key: ValueKey('food-visual-preview'), child: FoodScreen()) : Scaffold(body: StatefulBuilder(
            builder: (context, setState) => HomePage(
              selectedDate: picked,
              onDateChanged: (day) => setState(() => picked = day),
            ),
          )),
        ),
      ),
    );
    await pumpFrames(tester);
  }

  Future<void> openCalendar(WidgetTester tester) async {
    await tester.tap(find.bySemanticsIdentifier('home-date-picker'));
    await pumpFrames(tester);
  }

  Future<void> closeCalendar(WidgetTester tester) async {
    Navigator.of(tester.element(find.byType(DiaryTableCalendar))).pop();
    await pumpFrames(tester);
  }

  DiaryTableCalendar calendar(WidgetTester tester) =>
      tester.widget<DiaryTableCalendar>(find.byType(DiaryTableCalendar));

  Future<void> moveBoundaryTo(WidgetTester tester, int hours) async {
    config.dayStartOffsetHours = hours;
    // What the day-boundary dialog does on save.
    diaryBloc.add(const LoadDiaryYearEvent());
    homeBloc.showDay(DayBoundaryCalc.currentLogicalDay(hours), homeFixture());
    await pumpFrames(tester);
  }

  testWidgets('meal expands in the diary and plus opens the selected meal directly', (tester) async {
    await pumpDiary(tester);
    final breakfast = find.bySemanticsIdentifier('home-meal-breakfastType');
    final scroll = find.descendant(of: find.byType(HomePage), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(breakfast, 200, scrollable: scroll);
    await tester.tap(breakfast);
    await pumpFrames(tester);
    expect(find.byType(HomePage), findsOneWidget);
    expect(tester.widget<HomeMealScreen>(find.byType(HomeMealScreen)).embedded, isTrue);
    expect(find.byType(IntakeVerticalList), findsOneWidget);
    expect(find.ancestor(of: find.byType(IntakeVerticalList), matching: find.byType(MealSummaryCard)), findsOneWidget);
    expect(find.bySemanticsIdentifier('add-meal-placeholder'), findsNothing);
    expect(find.bySemanticsIdentifier('home-meal-add-breakfastType'), findsOneWidget);
    expect(find.bySemanticsIdentifier('intake-section-menu'), findsOneWidget);
    await tester.ensureVisible(breakfast);
    await tester.tap(breakfast);
    await pumpFrames(tester);
    expect(find.byType(HomeMealScreen), findsNothing);
    final add = find.bySemanticsIdentifier('home-meal-add-breakfastType');
    await tester.ensureVisible(add);
    await tester.tap(add);
    await pumpFrames(tester);
    final routeContext = tester.element(find.text('Add meal route'));
    final args = ModalRoute.of(routeContext)!.settings.arguments as AddMealScreenArguments;
    expect(args.mealType, AddMealType.breakfastType);
  });

  testWidgets('opens on the logical day, with the today marker on it', (
    tester,
  ) async {
    await pumpDiary(tester);
    await openCalendar(tester);

    expect(calendar(tester).selectedDate, _logicalToday);
    expect(calendar(tester).currentDate, _logicalToday);
    final table = tester.widget<TableCalendar<dynamic>>(
      find.byWidgetPredicate((w) => w is TableCalendar),
    );
    expect(table.currentDay, _logicalToday);
    expect(calendarDayBloc.loadedDays, isEmpty);
  });

  testWidgets('follows today when the boundary moves', (tester) async {
    await pumpDiary(tester);
    await openCalendar(tester);

    await closeCalendar(tester);
    await moveBoundaryTo(tester, 0);
    await openCalendar(tester);

    expect(calendar(tester).currentDate, _calendarToday);
    expect(calendar(tester).selectedDate, _calendarToday);
    expect(calendarDayBloc.loadedDays, isEmpty);
  });

  testWidgets('a picked day stays picked when the boundary moves', (
    tester,
  ) async {
    await pumpDiary(tester);
    await openCalendar(tester);
    final picked = DateTime.utc(2026, 10, 3);
    calendar(tester).onDateSelected(picked, const {});
    await pumpFrames(tester);
    final loadsBefore = calendarDayBloc.loadedDays.length;

    await moveBoundaryTo(tester, 0);
    await openCalendar(tester);

    expect(calendar(tester).currentDate, _calendarToday);
    expect(calendar(tester).selectedDate, DateTime(2026, 10, 3));
    expect(calendarDayBloc.loadedDays.length, loadsBefore);
  });
  testWidgets('week strip selects a real previous day and disables future days', (tester) async {
    await pumpDiary(tester);
    final future = find.bySemanticsIdentifier('home-week-day-2026-10-11');
    // A Sunday-start locale may put the following Sunday in the next week.
    if (future.evaluate().isNotEmpty) {
      expect(tester.widget<Semantics>(future).properties.enabled, isFalse);
    }
    await tester.tap(find.bySemanticsIdentifier('home-week-day-2026-10-9'));
    await pumpFrames(tester);
    expect(calendarDayBloc.loadedDays.last, DateTime(2026, 10, 9));
  });

  // Actual Flutter renderer, isolated fixture. Not a screenshot of a user's
  // account and not an HTML reconstruction. Opt-in update mode exports PNGs
  // without silently approving them as golden baselines.
  if (const bool.fromEnvironment('CAPTURE_DESIGN'))
    for (final dark in [false, true])
      testWidgets('export food reference frame dark=$dark', (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final loader = FontLoader('PreviewSans');
        // Use the runner's installed sans-serif, not the test Ahem font.
        // Device font rasterization will differ from this fixture.
        for (final path in [
          '/usr/share/fonts/truetype/liberation2/LiberationSans-Regular.ttf',
          '/usr/share/fonts/truetype/liberation2/LiberationSans-Bold.ttf',
          '/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf',
          '/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf',
        ]) {
          final file = File(path);
          if (file.existsSync()) {
            loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
          }
        }
        await tester.runAsync(loader.load);
        final palette = dark ? AppDesignTokens.custom.darkPalette : AppDesignTokens.custom.lightPalette;
        final base = buildAppTheme(palette, variant: AppDesignVariant.custom);
        final theme = base.copyWith(
          textTheme: base.textTheme.apply(fontFamily: 'PreviewSans'),
          appBarTheme: base.appBarTheme.copyWith(
            titleTextStyle: base.appBarTheme.titleTextStyle?.copyWith(fontFamily: 'PreviewSans'),
          ),
        );
        const meal = MealEntity(
          code: 'visual-fixture', name: 'Овсяная каша с ягодами', brands: null,
          url: null, mealQuantity: '100', mealUnit: 'g', servingQuantity: null,
          servingUnit: null, servingSize: null, source: MealSourceEntity.custom,
          nutriments: MealNutrimentsEntity(
            energyKcal100: 150, carbohydrates100: 22, fat100: 4,
            proteins100: 6, sugars100: null, saturatedFat100: null, fiber100: null,
          ),
        );
        await pumpDiary(tester, theme: theme, capture: true, breakfast: [
          IntakeEntity(id: 'visual', unit: 'g', amount: 300, type: IntakeTypeEntity.breakfast,
            meal: meal, dateTime: _logicalToday),
        ]);
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byKey(const ValueKey('food-visual-preview')),
          matchesGoldenFile('visual/food-${dark ? 'dark' : 'light'}.png'),
        );
        await tester.pumpWidget(const SizedBox());
      });

}
