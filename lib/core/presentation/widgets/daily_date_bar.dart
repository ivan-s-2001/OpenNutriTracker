import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/diary_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/widgets/diary_table_calendar.dart';

/// Shared day navigation. Null means the current logical day, not the
/// wall-clock midnight. Selected dates are labels, not entry timestamps.
class DailyDateBar extends StatelessWidget {
  final DateTime selected;
  final DateTime today;
  final ValueChanged<DateTime?> onDateChanged;
  final String identifier;

  const DailyDateBar({
    super.key,
    required this.selected,
    required this.today,
    required this.onDateChanged,
    required this.identifier,
  });

  void _selectDay(DateTime date, DateTime today) {
    final normalized = DateUtils.dateOnly(date);
    if (normalized.isAfter(today) ||
        normalized.isBefore(DateUtils.addDaysToDate(today, -365 * 5))) return;
    onDateChanged(DateUtils.isSameDay(normalized, today) ? null : normalized);
  }

  @override
  Widget build(BuildContext context) {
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
              identifier: identifier,
              child: TextButton(
                onPressed: () => _pickDay(context, selected, today),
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

  Future<void> _pickDay(BuildContext context, DateTime selected, DateTime today) async {
    final diaryBloc = locator<DiaryBloc>();
    diaryBloc.add(const LoadDiaryYearEvent());
    final day = await showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          child: BlocBuilder<DiaryBloc, DiaryState>(
            bloc: diaryBloc,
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
    if (context.mounted && day != null) _selectDay(day, today);
  }

}
