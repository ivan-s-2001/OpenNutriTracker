import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/domain/usecase/import_workouts_usecase.dart';
import 'package:opennutritracker/core/presentation/widgets/disclaimer_dialog.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/calendar_day_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/diary_bloc.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/features/home/presentation/widgets/home_overview.dart';

/// The one primary destination. Data and lifecycle live here; the overview
/// itself is a presentation-only composition of small components.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  final log = Logger('HomePage');
  late final HomeBloc _homeBloc;
  bool _disclaimerOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _homeBloc = locator<HomeBloc>();
    _homeBloc.add(const LoadItemsEvent());
    unawaited(_importHealthWorkouts());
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
      log.info('App resumed');
      _homeBloc.add(const LoadItemsEvent());
      unawaited(_importHealthWorkouts());
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<HomeBloc, HomeState>(
    bloc: _homeBloc,
    builder: (context, state) {
      if (state is! HomeLoadedState) {
        return const Center(child: CircularProgressIndicator());
      }
      if (state.showDisclaimerDialog && !_disclaimerOpen) {
        _disclaimerOpen = true;
        WidgetsBinding.instance.addPostFrameCallback((_) => _showDisclaimer());
      }
      return HomeOverview(bloc: _homeBloc, state: state);
    },
  );

  Future<void> _showDisclaimer() async {
    if (!mounted) return;
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (_) => const DisclaimerDialog(),
      );
      if (confirmed != null && mounted) {
        _homeBloc.saveConfigData(confirmed);
        _homeBloc.add(const LoadItemsEvent());
      }
    } finally {
      _disclaimerOpen = false;
    }
  }

  Future<void> _importHealthWorkouts() async {
    final imported = await locator<ImportWorkoutsUsecase>().importIfDue();
    if (imported == 0 || !mounted) return;
    _homeBloc.add(const LoadItemsEvent());
    locator<DiaryBloc>().add(const LoadDiaryYearEvent());
    locator<CalendarDayBloc>().add(RefreshCalendarDayEvent());
  }
}
