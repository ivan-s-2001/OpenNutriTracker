import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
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
  final bool showWeek;

  const DailyDateBar({
    super.key,
    required this.selected,
    required this.today,
    required this.onDateChanged,
    required this.identifier,
    this.showWeek = false,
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
    final palette = AppPalette.of(context);
    final dateText = selected.year == today.year
        ? local.formatMediumDate(selected)
        : local.formatCompactDate(selected);
    final dayRow = Padding(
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
              container: true,
              label: local.formatFullDate(selected),
              child: TextButton(
                onPressed: () => _pickDay(context, selected, today),
                style: TextButton.styleFrom(foregroundColor: palette.textStrong),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(child: Text(dateText, textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium)),
                    const SizedBox(width: Dimens.spacing4),
                    Icon(Icons.expand_more_rounded, size: 20, color: palette.textMuted),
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
    if (!showWeek) return dayRow;
    final startOffset = (selected.weekday % 7 - local.firstDayOfWeekIndex + 7) % 7;
    final first = DateUtils.addDaysToDate(selected, -startOffset);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        dayRow,
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
          child: Row(
            children: [
              for (var index = 0; index < 7; index++)
                Expanded(child: Builder(builder: (context) {
                  final day = DateUtils.addDaysToDate(first, index);
                  final active = DateUtils.isSameDay(day, selected);
                  final available = !day.isAfter(today) &&
                      !day.isBefore(DateUtils.addDaysToDate(today, -365 * 5));
                  return Semantics(
                    identifier: 'home-week-day-${day.year}-${day.month}-${day.day}',
                    label: local.formatFullDate(day),
                    selected: active,
                    button: true,
                    enabled: available,
                    excludeSemantics: true,
                    onTap: available ? () => _selectDay(day, today) : null,
                    child: InkWell(
                      onTap: available ? () => _selectDay(day, today) : null,
                      borderRadius: BorderRadius.circular(20),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(local.narrowWeekdays[day.weekday % 7],
                              style: Theme.of(context).textTheme.labelSmall?.copyWith(color: palette.textMuted)),
                            const SizedBox(height: 3),
                            Container(
                              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                              padding: const EdgeInsets.all(4),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: active ? palette.textStrong : Colors.transparent,
                                shape: BoxShape.circle,
                              ),
                              child: Text(local.formatDecimal(day.day), style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                color: active ? palette.surface : available ? palette.textStrong : palette.textMuted.withValues(alpha: 0.6),
                                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                              )),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                })),
            ],
          ),
        ),
      ],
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
