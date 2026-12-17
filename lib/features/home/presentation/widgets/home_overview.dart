import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/empty_hint.dart';
import 'package:opennutritracker/core/presentation/widgets/low_kcal_warning_card.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/calc/calorie_goal_calc.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/features/add_meal/presentation/add_meal_type.dart';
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
  const HomeOverview({super.key, required this.bloc, required this.state});

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final meals = [
      (AddMealType.breakfastType, state.breakfastIntakeList, state.breakfastKcalTarget, state.breakfastSharePct),
      (AddMealType.lunchType, state.lunchIntakeList, state.lunchKcalTarget, state.lunchSharePct),
      (AddMealType.dinnerType, state.dinnerIntakeList, state.dinnerKcalTarget, state.dinnerSharePct),
      (AddMealType.snackType, state.snackIntakeList, state.snackKcalTarget, state.snackSharePct),
    ];
    final hasNoEntries = meals.every((m) => m.$2.isEmpty) && state.userActivityList.isEmpty;
    final activityMinutes = state.userActivityList.fold<double>(0, (sum, a) => sum + a.duration);
    final activityKcal = state.userActivityList.fold<double>(0, (sum, a) => sum + a.burnedKcal);

    return ListView(
      key: const PageStorageKey('home-overview'),
      padding: const EdgeInsets.only(top: Dimens.spacing8, bottom: 96),
      children: [
        OverviewLinkCard(
          identifier: 'nav-diary',
          icon: Icons.calendar_today_outlined,
          title: MaterialLocalizations.of(context).formatFullDate(bloc.currentDay),
          subtitle: s.diaryLabel,
          onTap: () => Navigator.of(context).pushNamed(NavigationOptions.diaryRoute),
        ),
        DashboardWidget(
          totalKcalDaily: state.totalKcalDaily,
          totalKcalLeft: state.totalKcalLeft,
          totalKcalSupplied: state.totalKcalSupplied,
          totalKcalBurned: state.totalKcalBurned,
          totalCarbsIntake: state.totalCarbsIntake,
          totalFatsIntake: state.totalFatsIntake,
          totalProteinsIntake: state.totalProteinsIntake,
          totalCarbsGoal: state.totalCarbsGoal,
          totalFatsGoal: state.totalFatsGoal,
          totalProteinsGoal: state.totalProteinsGoal,
        ),
        if (CalorieGoalCalc.isBelowRecommendedDailyKcalFloor(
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
                builder: (_) => HomeMealScreen(type: type, bloc: bloc),
              )),
            ),
        const SizedBox(height: Dimens.spacing12),
        Padding(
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
        const FastingHomeChip(),
        if (state.showActivityTracking)
          OverviewLinkCard(
            identifier: 'home-activity-summary',
            icon: Icons.directions_run_outlined,
            title: s.activityLabel,
            subtitle: '${activityMinutes.round()} ${s.minuteShortLabel} · ${EnergyDisplay.formatWithUnit(context, activityKcal)}',
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              settings: const RouteSettings(name: NavigationOptions.homeActivityRoute),
              builder: (_) => HomeActivityScreen(bloc: bloc),
            )),
          ),
        const SizedBox(height: Dimens.spacing12),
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
