import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/tracked_day_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/presentation/section_screen.dart';
import 'package:opennutritracker/core/presentation/widgets/delete_dialog.dart';
import 'package:opennutritracker/core/presentation/widgets/edit_dialog.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/features/add_meal/presentation/add_meal_type.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/calendar_day_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/diary_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/widgets/diary_sort_type.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/features/home/presentation/widgets/intake_vertical_list.dart';
import 'package:opennutritracker/features/meal_detail/presentation/bloc/meal_detail_bloc.dart';
import 'package:opennutritracker/generated/l10n.dart';

/// One meal detail screen for today and historical dates. A historical
/// mutation always receives the calendar day, never the current clock.
class HomeMealScreen extends StatefulWidget {
  final AddMealType type;
  final HomeBloc bloc;
  final DateTime? selectedDay;
  /// Reuse the same editing and sorting flow directly in the food diary.
  final bool embedded;
  const HomeMealScreen({super.key, required this.type, required this.bloc, this.selectedDay, this.embedded = false});

  @override
  State<HomeMealScreen> createState() => _HomeMealScreenState();
}

class _HomeMealScreenState extends State<HomeMealScreen> {
  late final CalendarDayBloc _calendar = locator<CalendarDayBloc>();
  DiarySortType _sort = DiarySortType.timeAdded;

  @override
  void initState() {
    super.initState();
    _loadSort();
  }

  Future<void> _loadSort() async {
    final config = await locator<GetConfigUsecase>().getConfig();
    final index = config.diarySortPreferences?[widget.type.getIntakeType().name];
    if (mounted && index != null && index >= 0 && index < DiarySortType.values.length) {
      setState(() => _sort = DiarySortType.values[index]);
    }
  }

  void _setSort(DiarySortType sort) {
    setState(() => _sort = sort);
    _calendar.setDiarySortPreference(widget.type.getIntakeType().name, sort.index);
  }

  @override
  Widget build(BuildContext context) {
    final content = BlocBuilder<HomeBloc, HomeState>(
      bloc: widget.bloc,
      builder: (context, state) {
        if (state is! HomeLoadedState) {
          return const Center(child: CircularProgressIndicator());
        }
        final selected = widget.selectedDay;
        if (selected == null) return _buildList(state, null);
        return BlocBuilder<CalendarDayBloc, CalendarDayState>(
          bloc: _calendar,
          builder: (context, historical) {
            if (historical is! CalendarDayLoaded ||
                !DateUtils.isSameDay(historical.selectedDay, selected)) {
              return const Center(child: CircularProgressIndicator());
            }
            return _buildList(state, historical);
          },
        );
      },
    );
    return widget.embedded
        ? content
        : SectionScreen(title: widget.type.getTypeName(context), child: content);
  }

  Widget _buildList(HomeLoadedState state, CalendarDayLoaded? history) {
    final type = widget.type;
    final (intakes, target) = switch (type) {
      AddMealType.breakfastType => (history?.breakfastIntakeList ?? state.breakfastIntakeList, history?.breakfastKcalTarget ?? state.breakfastKcalTarget),
      AddMealType.lunchType => (history?.lunchIntakeList ?? state.lunchIntakeList, history?.lunchKcalTarget ?? state.lunchKcalTarget),
      AddMealType.dinnerType => (history?.dinnerIntakeList ?? state.dinnerIntakeList, history?.dinnerKcalTarget ?? state.dinnerKcalTarget),
      AddMealType.snackType => (history?.snackIntakeList ?? state.snackIntakeList, history?.snackKcalTarget ?? state.snackKcalTarget),
    };
    final day = widget.selectedDay ?? DateUtils.dateOnly(widget.bloc.currentDay);
    final list = IntakeVerticalList(
          day: widget.selectedDay ?? DateTime.now(),
          title: type.getTypeName(context),
          listIcon: type.getIntakeType().getIconData(),
          addMealType: type,
          intakeList: _sort.apply(intakes),
          usesImperialUnits: state.usesImperialUnits,
          showMealMacros: state.showMealMacros,
          mealKcalTarget: target,
          trackedDayEntity: history?.trackedDayEntity,
          detailMode: true,
          compactHeader: widget.embedded,
          sortType: _sort,
          onSortTypeChanged: _setSort,
          onDeleteIntakeCallback: (intake, _) => _delete(intake, day),
          onItemLongPressedCallback: (context, intake) => _confirmDelete(context, intake, day),
          onItemTappedCallback: (context, intake, imperial) => _edit(context, intake, imperial, day),
          onCopyIntakeCallback: history == null ? null : _copyToToday,
    );
    if (widget.embedded) return list;
    return ListView(
      padding: const EdgeInsets.only(bottom: Dimens.spacing24),
      children: [
        if (widget.selectedDay != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing16, vertical: Dimens.spacing4),
            child: Text(MaterialLocalizations.of(context).formatFullDate(day)),
          ),
        list,
      ],
    );
  }

  void _refresh(HomeBloc bloc, CalendarDayBloc calendar) {
    if (!bloc.isClosed) bloc.add(const LoadItemsEvent());
    locator<DiaryBloc>().add(const LoadDiaryYearEvent());
    if (!calendar.isClosed) calendar.add(const RefreshCalendarDayEvent());
  }

  Future<void> _delete(IntakeEntity intake, DateTime day) async {
    final bloc = widget.bloc;
    final calendar = _calendar;
    final stamp = ProfileStamp.now();
    final screenContext = context;
    await withTrackedDayLockOnProfile(() async {
      await calendar.deleteIntakeItem(screenContext, intake, day);
    }, startedOn: stamp);
    if (stamp.isCurrent) _refresh(bloc, calendar);
  }

  Future<void> _confirmDelete(BuildContext context, IntakeEntity intake, DateTime day) async {
    final bloc = widget.bloc;
    final calendar = _calendar;
    final stamp = ProfileStamp.now();
    final confirmed = await showDialog<bool>(
      context: context, builder: (_) => const DeleteDialog(),
    );
    // A row or even its inline section may disappear when today advances.
    // Confirmation belongs to the captured entry/day, not the live widget.
    if (confirmed != true || !stamp.isCurrent) return;
    await withTrackedDayLockOnProfile(() async {
      await calendar.deleteIntakeItem(context, intake, day);
    }, startedOn: stamp);
    if (stamp.isCurrent) _refresh(bloc, calendar);
  }

  Future<void> _edit(BuildContext context, IntakeEntity intake, bool imperial, DateTime day) async {
    final bloc = widget.bloc;
    final calendar = _calendar;
    final stamp = ProfileStamp.now();
    final amount = await showDialog<double>(
      context: context,
      builder: (_) => EditDialog(intakeEntity: intake, usesImperialUnits: imperial),
    );
    if (amount == null || !stamp.isCurrent) return;
    await withTrackedDayLockOnProfile(() async {
      await calendar.updateIntakeItem(intake.id, {'amount': amount}, day);
    }, startedOn: stamp);
    if (!stamp.isCurrent) return;
    _refresh(bloc, calendar);
    if (!mounted) return;
    ScaffoldMessenger.of(this.context).showSnackBar(SnackBar(content: Text(S.of(this.context).itemUpdatedSnackbar)));
  }

  Future<void> _copyToToday(IntakeEntity intake, TrackedDayEntity? _, AddMealType? type) async {
    if (!mounted) return;
    await locator<MealDetailBloc>().addIntake(
      context, intake.unit, intake.amount.toString(),
      type?.getIntakeType() ?? intake.type, intake.meal, DateTime.now(),
    );
    widget.bloc.add(const LoadItemsEvent());
    locator<DiaryBloc>().add(const LoadDiaryYearEvent());
  }
}
