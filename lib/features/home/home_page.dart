import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/domain/usecase/import_workouts_usecase.dart';
import 'package:opennutritracker/core/presentation/widgets/disclaimer_dialog.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/features/diary/presentation/widgets/diary_table_calendar.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/calendar_day_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/diary_bloc.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/features/home/presentation/widgets/home_overview.dart';

/// The one primary destination. Data and lifecycle live here; the overview
/// itself is a presentation-only composition of small components.
class HomePage extends StatefulWidget {
  final DateTime? selectedDate;
  final ValueChanged<DateTime?>? onDateChanged;
  const HomePage({super.key, this.selectedDate, this.onDateChanged});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  final log = Logger('HomePage');
  late final HomeBloc _homeBloc;
  late final CalendarDayBloc _calendarBloc;
  late final DiaryBloc _diaryBloc;
  bool _disclaimerOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _homeBloc = locator<HomeBloc>();
    _calendarBloc = locator<CalendarDayBloc>();
    _diaryBloc = locator<DiaryBloc>();
    _loadSelectedDay();
    _homeBloc.add(const LoadItemsEvent());
    unawaited(_importHealthWorkouts());
  }

  void _loadSelectedDay() {
    final day = widget.selectedDate;
    if (day != null) _calendarBloc.add(LoadCalendarDayEvent(day));
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedDate != widget.selectedDate) _loadSelectedDay();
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
      _loadSelectedDay();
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
      final today = DateUtils.dateOnly(_homeBloc.currentDay);
      final picked = widget.selectedDate;
      final selected = picked != null && !picked.isAfter(today) ? picked : today;
      if (picked != null && picked.isAfter(today)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && widget.selectedDate == picked) widget.onDateChanged?.call(null);
        });
      }
      final isToday = DateUtils.isSameDay(selected, today);
      return Column(
        children: [
          _dateBar(context, selected, today),
          Expanded(
            child: isToday
                ? HomeOverview(bloc: _homeBloc, state: state)
                : BlocBuilder<CalendarDayBloc, CalendarDayState>(
                    bloc: _calendarBloc,
                    builder: (context, historical) {
                      if (historical is! CalendarDayLoaded ||
                          !DateUtils.isSameDay(historical.selectedDay, selected)) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      return HomeOverview(
                        bloc: _homeBloc,
                        state: state,
                        history: historical,
                        selectedDay: selected,
                      );
                    },
                  ),
          ),
        ],
      );
    },
  );

  void _selectDay(DateTime date, DateTime today) {
    final normalized = DateUtils.dateOnly(date);
    if (normalized.isAfter(today) ||
        normalized.isBefore(DateUtils.addDaysToDate(today, -365 * 5))) return;
    widget.onDateChanged?.call(DateUtils.isSameDay(normalized, today) ? null : normalized);
  }

  Widget _dateBar(BuildContext context, DateTime selected, DateTime today) {
    final local = MaterialLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing8),
      child: Row(
        children: [
          IconButton(
            tooltip: local.formatFullDate(DateUtils.addDaysToDate(selected, -1)),
            onPressed: selected.isAfter(DateUtils.addDaysToDate(today, -365 * 5))
                ? () => _selectDay(DateUtils.addDaysToDate(selected, -1), today)
                : null,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: Semantics(
              identifier: 'home-date-picker',
              child: TextButton(
                onPressed: () => _pickDay(selected, today),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.calendar_today_outlined, size: 18),
                    const SizedBox(width: Dimens.spacing8),
                    Flexible(child: Text(local.formatFullDate(selected), textAlign: TextAlign.center)),
                  ],
                ),
              ),
            ),
          ),
          if (!DateUtils.isSameDay(selected, today))
            IconButton(
              tooltip: local.formatFullDate(today),
              onPressed: () => _selectDay(today, today),
              icon: const Icon(Icons.today_rounded),
            ),
          IconButton(
            tooltip: local.formatFullDate(DateUtils.addDaysToDate(selected, 1)),
            onPressed: selected.isBefore(today)
                ? () => _selectDay(DateUtils.addDaysToDate(selected, 1), today)
                : null,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }

  Future<void> _pickDay(DateTime selected, DateTime today) async {
    _diaryBloc.add(const LoadDiaryYearEvent());
    final day = await showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          child: BlocBuilder<DiaryBloc, DiaryState>(
            bloc: _diaryBloc,
            builder: (context, state) {
              if (state is! DiaryLoadedState) {
                return const SizedBox(height: 220, child: Center(child: CircularProgressIndicator()));
              }
              return DiaryTableCalendar(
                trackedDaysMap: state.trackedDayMap,
                daysWithEntries: state.daysWithEntries,
                calendarDurationDays: const Duration(days: 365 * 5),
                currentDate: today,
                selectedDate: selected,
                focusedDate: selected,
                allowFuture: false,
                onDateSelected: (date, _) => Navigator.pop(sheetContext, date),
              );
            },
          ),
        ),
      ),
    );
    if (mounted && day != null) _selectDay(day, today);
  }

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
