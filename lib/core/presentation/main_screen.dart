import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/domain/usecase/import_workouts_usecase.dart';
import 'package:opennutritracker/core/presentation/widgets/app_header.dart';
import 'package:opennutritracker/core/presentation/widgets/demo_mode_banner.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/calendar_day_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/diary_bloc.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/features/home/presentation/widgets/overview_link_card.dart';
import 'package:opennutritracker/features/home/presentation/widgets/quick_weight_widget.dart';
import 'package:opennutritracker/app/navigation/module_registry.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/presentation/widgets/content_width.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/health_rationale_service.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/generated/l10n.dart';

/// App-level dashboard: shared measurements and registered module entries.
/// The common daily data provider is reused without mounting Food.
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  bool _checkingHealthRationale = false;
  bool _isDemoData = false;
  late final HomeBloc _homeBloc = locator<HomeBloc>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _homeBloc.add(const LoadItemsEvent());
    unawaited(_loadConfig());
    unawaited(_importHealthWorkouts());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_maybeOpenHealthRationale());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      _homeBloc.add(const LoadItemsEvent());
      locator<CalendarDayBloc>().add(const RefreshCalendarDayEvent());
      unawaited(_loadConfig());
      unawaited(_importHealthWorkouts());
      unawaited(_maybeOpenHealthRationale());
    }
  }

  Future<void> _loadConfig() async {
    final config = await locator<GetConfigUsecase>().getConfig();
    if (mounted) setState(() => _isDemoData = config.isDemoData);
  }

  Future<void> _importHealthWorkouts() async {
    try {
      final imported = await locator<ImportWorkoutsUsecase>().importIfDue();
      if (imported == 0 || !mounted) return;
      _homeBloc.add(const LoadItemsEvent());
      locator<DiaryBloc>().add(const LoadDiaryYearEvent());
      locator<CalendarDayBloc>().add(const RefreshCalendarDayEvent());
    } catch (error, stack) {
      // An unavailable device import must not prevent the dashboard opening.
      debugPrint('Workout import failed: $error\n$stack');
    }
  }

  Future<void> _openWeightHistory() async {
    await Navigator.of(context).pushNamed(NavigationOptions.weightHistoryRoute);
    if (mounted) _homeBloc.add(const LoadItemsEvent());
  }

  // This is an app-level Android intent, not a feature tile action.
  Future<void> _maybeOpenHealthRationale() async {
    if (_checkingHealthRationale) return;
    _checkingHealthRationale = true;
    final bool requested;
    try {
      requested = await HealthRationaleService.consumePendingRequest();
    } finally {
      _checkingHealthRationale = false;
    }
    if (!requested || !mounted) return;
    await Navigator.of(context).pushNamed(NavigationOptions.healthSyncRoute);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: appHeader(context, title: s.homeLabel, showProfile: true),
      body: ContentWidth(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: Dimens.spacing16),
          children: [
            if (_isDemoData) const DemoModeBanner(),
            // Wrap allows further modules without changing the route shell.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing16),
              child: Wrap(
              spacing: Dimens.spacing12,
              runSpacing: Dimens.spacing12,
              children: [
                for (final module in appModules)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 192),
                  child: Semantics(
                    identifier: 'module-${module.id}',
                    button: true,
                    child: AppCard(
                      width: double.infinity,
                      onTap: () => Navigator.of(context).pushNamed(
                        module.entryRoute,
                      ),
                      padding: const EdgeInsets.all(Dimens.spacing16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            module.icon,
                            size: 32,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(height: Dimens.spacing24),
                          Text(module.title(context), style: theme.textTheme.titleMedium),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              ),
            ),
            const SizedBox(height: Dimens.spacing16),
            BlocBuilder<HomeBloc, HomeState>(
              bloc: _homeBloc,
              builder: (context, state) {
                if (state is! HomeLoadedState) {
                  return const Center(child: CircularProgressIndicator());
                }
                final minutes = state.userActivityList.fold<double>(
                  0, (sum, entry) => sum + entry.duration,
                );
                return Column(
                  children: [
                    QuickWeightWidget(
                      weightKg: state.userWeightKg,
                      bodyWeightUnit: state.bodyWeightUnit,
                      onOpenHistory: _openWeightHistory,
                    ),
                    if (state.showActivityTracking)
                      OverviewLinkCard(
                        identifier: 'home-activity-summary',
                        icon: Icons.directions_run_outlined,
                        title: s.activityLabel,
                        subtitle: '${minutes.round()} ${s.minuteShortLabel} · '
                            '${EnergyDisplay.formatWithUnit(context, state.totalKcalBurned)}',
                        onTap: () => Navigator.of(context).pushNamed(
                          NavigationOptions.homeActivityRoute,
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
