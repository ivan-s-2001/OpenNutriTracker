import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/empty_hint.dart';
import 'package:opennutritracker/core/presentation/widgets/low_kcal_warning_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/calc/calorie_goal_calc.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/features/add_meal/presentation/add_meal_type.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/calendar_day_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/widgets/daily_nutrient_panel.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/features/home/presentation/screens/home_activity_screen.dart';
import 'package:opennutritracker/features/home/presentation/screens/home_meal_screen.dart';
import 'package:opennutritracker/features/home/presentation/widgets/dashboard_widget.dart';
import 'package:opennutritracker/features/home/presentation/widgets/fasting_home_chip.dart';
import 'package:opennutritracker/features/home/presentation/widgets/intake_vertical_list.dart';
import 'package:opennutritracker/features/home/presentation/widgets/meal_summary_card.dart';
import 'package:opennutritracker/features/home/presentation/widgets/overview_link_card.dart';
import 'package:opennutritracker/features/home/presentation/widgets/quick_water_widget.dart';
import 'package:opennutritracker/features/home/presentation/widgets/quick_weight_widget.dart';
import 'package:opennutritracker/generated/l10n.dart';

/// The daily dashboard: status first, decisions/actions second, deeper
/// information on its own route. Only this overview is a primary screen.
class HomeOverview extends StatelessWidget {
  final HomeBloc bloc;
  final HomeLoadedState state;
  final CalendarDayLoaded? history;
  final DateTime? selectedDay;
  const HomeOverview({super.key, required this.bloc, required this.state, this.history, this.selectedDay});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final meals = [
      (AddMealType.breakfastType, history?.breakfastIntakeList ?? state.breakfastIntakeList, history?.breakfastKcalTarget ?? state.breakfastKcalTarget, history?.breakfastSharePct ?? state.breakfastSharePct),
      (AddMealType.lunchType, history?.lunchIntakeList ?? state.lunchIntakeList, history?.lunchKcalTarget ?? state.lunchKcalTarget, history?.lunchSharePct ?? state.lunchSharePct),
      (AddMealType.dinnerType, history?.dinnerIntakeList ?? state.dinnerIntakeList, history?.dinnerKcalTarget ?? state.dinnerKcalTarget, history?.dinnerSharePct ?? state.dinnerSharePct),
      (AddMealType.snackType, history?.snackIntakeList ?? state.snackIntakeList, history?.snackKcalTarget ?? state.snackKcalTarget, history?.snackSharePct ?? state.snackSharePct),
    ];
    final activities = history?.userActivityList ?? state.userActivityList;
    final allIntakes = meals.expand((m) => m.$2).toList();
    final hasNoEntries = allIntakes.isEmpty && activities.isEmpty;
    final tracked = history?.trackedDayEntity;
    final isToday = history == null;
    final goal = isToday ? state.totalKcalDaily : (tracked?.calorieGoal ?? 0.0);
    final consumed = isToday ? state.totalKcalSupplied : allIntakes.fold<double>(0, (sum, i) => sum + i.totalKcal);
    final protein = isToday ? state.totalProteinsIntake : allIntakes.fold<double>(0, (sum, i) => sum + i.totalProteinsGram);
    final fat = isToday ? state.totalFatsIntake : allIntakes.fold<double>(0, (sum, i) => sum + i.totalFatsGram);
    final carbs = isToday ? state.totalCarbsIntake : allIntakes.fold<double>(0, (sum, i) => sum + i.totalCarbsGram);
    final activityMinutes = activities.fold<double>(0, (sum, a) => sum + a.duration);
    final activityKcal = activities.fold<double>(0, (sum, a) => sum + a.burnedKcal);

    return ListView(
      key: PageStorageKey('home-overview-${selectedDay ?? bloc.currentDay}'),
      padding: const EdgeInsets.only(top: Dimens.spacing8, bottom: 96),
      children: [
        DashboardWidget(
          totalKcalDaily: goal,
          totalKcalLeft: goal - consumed,
          totalKcalSupplied: consumed,
          totalKcalBurned: activityKcal,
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
            MealSummaryCard(
              type: type,
              intakes: intakes,
              targetKcal: target,
              showMealMacros: state.showMealMacros,
              onOpen: () => Navigator.of(context).push(MaterialPageRoute<void>(
                settings: const RouteSettings(name: NavigationOptions.homeMealRoute),
                builder: (_) => HomeMealScreen(type: type, bloc: bloc, selectedDay: selectedDay),
              )),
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
              QuickWeightWidget(weightKg: state.userWeightKg, bodyWeightUnit: state.bodyWeightUnit),
            ],
          ),
        ),
        if (isToday) const FastingHomeChip(),
        if (state.showActivityTracking)
          OverviewLinkCard(
            identifier: 'home-activity-summary',
            icon: Icons.directions_run_outlined,
            title: s.activityLabel,
            subtitle: '${activityMinutes.round()} ${s.minuteShortLabel} · ${EnergyDisplay.formatWithUnit(context, activityKcal)}',
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              settings: const RouteSettings(name: NavigationOptions.homeActivityRoute),
              builder: (_) => HomeActivityScreen(bloc: bloc, selectedDay: selectedDay),
            )),
          ),
        const SizedBox(height: Dimens.spacing12),
        if (allIntakes.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing16),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(s.micronutrientsLabel),
              children: [
                DailyNutrientPanel(
                  intakes: allIntakes,
                  selectedDay: selectedDay ?? bloc.currentDay,
                  trackedDay: tracked,
                ),
              ],
            ),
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
