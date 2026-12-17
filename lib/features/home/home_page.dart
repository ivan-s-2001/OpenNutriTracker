import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/daily_date_bar.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:opennutritracker/core/presentation/widgets/disclaimer_dialog.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/calendar_day_bloc.dart';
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

class _HomePageState extends State<HomePage> {
  late final HomeBloc _homeBloc;
  late final CalendarDayBloc _calendarBloc;
  bool _disclaimerOpen = false;

  @override
  void initState() {
    super.initState();
    _homeBloc = locator<HomeBloc>();
    _calendarBloc = locator<CalendarDayBloc>();
    _loadSelectedDay();
    _homeBloc.add(const LoadItemsEvent());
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
          DailyDateBar(
            selected: selected,
            today: today,
            identifier: 'home-date-picker',
            showWeek: true,
            onDateChanged: (day) => widget.onDateChanged?.call(day),
          ),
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

}
