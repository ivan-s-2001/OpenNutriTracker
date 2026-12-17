import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/empty_hint.dart';
import 'package:opennutritracker/core/presentation/widgets/low_kcal_warning_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/calc/calorie_goal_calc.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/features/add_meal/presentation/add_meal_type.dart';
import 'package:opennutritracker/features/add_meal/presentation/add_meal_screen.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/calendar_day_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/widgets/daily_nutrient_panel.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/features/home/presentation/screens/home_meal_screen.dart';
import 'package:opennutritracker/features/home/presentation/widgets/dashboard_widget.dart';
import 'package:opennutritracker/features/home/presentation/widgets/fasting_home_chip.dart';
import 'package:opennutritracker/features/home/presentation/widgets/intake_vertical_list.dart';
import 'package:opennutritracker/features/home/presentation/widgets/meal_summary_card.dart';
import 'package:opennutritracker/features/home/presentation/widgets/overview_link_card.dart';
import 'package:opennutritracker/features/home/presentation/widgets/quick_water_widget.dart';
import 'package:opennutritracker/generated/l10n.dart';

/// The daily dashboard: status first, decisions/actions second, deeper
/// information on its own route. Only this overview is a primary screen.
class HomeOverview extends StatefulWidget {
  final HomeBloc bloc;
  final HomeLoadedState state;
  final CalendarDayLoaded? history;
  final DateTime? selectedDay;
  const HomeOverview({super.key, required this.bloc, required this.state, this.history, this.selectedDay});

  @override
  State<HomeOverview> createState() => _HomeOverviewState();
}

class _HomeOverviewState extends State<HomeOverview> {
  final _expanded = <AddMealType>{};
  DateTime? _visibleDay;

  @override
  Widget build(BuildContext context) {
    final bloc = widget.bloc;
    final state = widget.state;
    final history = widget.history;
    final selectedDay = widget.selectedDay;
    final day = DateUtils.dateOnly(selectedDay ?? bloc.currentDay);
    // HomeBloc refreshes temporarily unmount the overview. Keep expansion
    // in the route's PageStorage, scoped to the displayed logical date.
    final storage = PageStorage.maybeOf(context);
    final storageId = 'food-expanded-meals-${day.toIso8601String()}';
    if (_visibleDay != day) {
      _visibleDay = day;
      final saved = storage?.readState(context, identifier: storageId);
      _expanded.clear();
      if (saved is List<AddMealType>) _expanded.addAll(saved);
    }
    final s = S.of(context);
    final meals = [
      (AddMealType.breakfastType, history?.breakfastIntakeList ?? state.breakfastIntakeList, history?.breakfastKcalTarget ?? state.breakfastKcalTarget, history?.breakfastSharePct ?? state.breakfastSharePct),
      (AddMealType.lunchType, history?.lunchIntakeList ?? state.lunchIntakeList, history?.lunchKcalTarget ?? state.lunchKcalTarget, history?.lunchSharePct ?? state.lunchSharePct),
      (AddMealType.dinnerType, history?.dinnerIntakeList ?? state.dinnerIntakeList, history?.dinnerKcalTarget ?? state.dinnerKcalTarget, history?.dinnerSharePct ?? state.dinnerSharePct),
      (AddMealType.snackType, history?.snackIntakeList ?? state.snackIntakeList, history?.snackKcalTarget ?? state.snackKcalTarget, history?.snackSharePct ?? state.snackSharePct),
    ];
    final allIntakes = meals.expand((m) => m.$2).toList();
    final hasNoEntries = allIntakes.isEmpty;
    final tracked = history?.trackedDayEntity;
    final isToday = history == null;
    final goal = isToday ? state.totalKcalDaily : (tracked?.calorieGoal ?? 0.0);
    final consumed = isToday ? state.totalKcalSupplied : allIntakes.fold<double>(0, (sum, i) => sum + i.totalKcal);
    final protein = isToday ? state.totalProteinsIntake : allIntakes.fold<double>(0, (sum, i) => sum + i.totalProteinsGram);
    final fat = isToday ? state.totalFatsIntake : allIntakes.fold<double>(0, (sum, i) => sum + i.totalFatsGram);
    final carbs = isToday ? state.totalCarbsIntake : allIntakes.fold<double>(0, (sum, i) => sum + i.totalCarbsGram);

    return ListView(
      key: PageStorageKey('home-overview-${selectedDay ?? bloc.currentDay}'),
      padding: const EdgeInsets.only(top: Dimens.spacing8, bottom: 96),
      children: [
        DashboardWidget(
          totalKcalDaily: goal,
          totalKcalLeft: goal - consumed,
          totalKcalSupplied: consumed,
          totalCarbsIntake: carbs,
          totalFatsIntake: fat,
          totalProteinsIntake: protein,
          totalCarbsGoal: isToday ? state.totalCarbsGoal : (tracked?.carbsGoal ?? 0.0),
          totalFatsGoal: isToday ? state.totalFatsGoal : (tracked?.fatGoal ?? 0.0),
          totalProteinsGoal: isToday ? state.totalProteinsGoal : (tracked?.proteinGoal ?? 0.0),
          showGoalInfo: isToday,
        ),
        if (isToday && CalorieGoalCalc.isBelowRecommendedDailyKcalFloor(
          goalKcal: state.totalKcalDaily,
          gender: state.userGender,
          caloriesProfile: state.userCaloriesProfile,
        ))
          LowKcalWarningCard(
            thresholdKcal: CalorieGoalCalc.recommendedDailyKcalFloor(
              gender: state.userGender,
              caloriesProfile: state.userCaloriesProfile,
            ),
          ),
        if (hasNoEntries)
          EmptyHint(icon: Icons.add_circle_outline_rounded, title: s.homeFirstMealHint),
        const SizedBox(height: Dimens.spacing12),
        for (final (type, intakes, target, share) in meals)
          if (IntakeVerticalList.isShown(sharePct: share, intakes: intakes))
            Column(
              key: ValueKey(type),
              children: [
                MealSummaryCard(
                  type: type,
                  intakes: intakes,
                  targetKcal: target,
                  showMealMacros: state.showMealMacros,
                  expanded: _expanded.contains(type),
                  onOpen: () => setState(() {
                    if (!_expanded.remove(type)) _expanded.add(type);
                    storage?.writeState(context, _expanded.toList(), identifier: storageId);
                  }),
                  onAdd: () => Navigator.of(context).pushNamed(
                    NavigationOptions.addMealRoute,
                    arguments: AddMealScreenArguments(
                      type, selectedDay ?? DateTime.now(),
                    ),
                  ),
                ),
                if (_expanded.contains(type))
                  HomeMealScreen(
                    key: ValueKey((type, day)),
                    type: type,
                    bloc: bloc,
                    selectedDay: selectedDay,
                    embedded: true,
                  ),
              ],
            ),
        const SizedBox(height: Dimens.spacing12),
        if (isToday) Padding(
          padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing16, vertical: Dimens.spacing4),
          child: Wrap(
            spacing: Dimens.spacing12,
            runSpacing: Dimens.spacing8,
            children: [
              QuickWaterWidget(
                waterMlToday: state.waterMlToday,
                waterGoalMl: state.waterGoalMl,
                usesImperialUnits: state.usesImperialUnits,
              ),
            ],
          ),
        ),
        if (isToday) const FastingHomeChip(),
        const SizedBox(height: Dimens.spacing12),
        if (allIntakes.isNotEmpty)
          DailyNutrientPanel(
            intakes: allIntakes,
            selectedDay: selectedDay ?? bloc.currentDay,
            trackedDay: tracked,
          ),
        OverviewLinkCard(
          identifier: 'nav-trends',
          icon: Icons.insights_outlined,
          title: s.trendsLabel,
          onTap: () => Navigator.of(context).pushNamed(NavigationOptions.trendsRoute),
        ),
        OverviewLinkCard(
          identifier: 'home-library',
          icon: Icons.menu_book_outlined,
          title: s.recipesLabel,
          onTap: () => Navigator.of(context).pushNamed(NavigationOptions.recipesRoute),
        ),
      ],
    );
  }
}
