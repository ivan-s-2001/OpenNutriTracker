import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:opennutritracker/core/domain/entity/user_activity_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_user_usecase.dart';
import 'package:opennutritracker/core/presentation/section_screen.dart';
import 'package:opennutritracker/core/presentation/widgets/activity_vertial_list.dart';
import 'package:opennutritracker/core/presentation/widgets/copy_or_delete_dialog.dart';
import 'package:opennutritracker/core/presentation/widgets/delete_dialog.dart';
import 'package:opennutritracker/core/presentation/widgets/edit_activity_dialog.dart';
import 'package:opennutritracker/core/presentation/widgets/daily_date_bar.dart';
import 'package:opennutritracker/core/utils/calc/met_calc.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/tracked_day_lock.dart';
import 'package:opennutritracker/features/activity_detail/presentation/bloc/activity_detail_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/calendar_day_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/diary_bloc.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/generated/l10n.dart';

class HomeActivityScreen extends StatefulWidget {
  final HomeBloc bloc;
  final DateTime? selectedDay;
  const HomeActivityScreen({super.key, required this.bloc, this.selectedDay});

  @override
  State<HomeActivityScreen> createState() => _HomeActivityScreenState();
}

class _HomeActivityScreenState extends State<HomeActivityScreen> {
  late DateTime? _selectedDay = widget.selectedDay;
  HomeBloc get bloc => widget.bloc;

  void _selectDate(DateTime? day) {
    setState(() => _selectedDay = day);
    if (day != null) locator<CalendarDayBloc>().add(LoadCalendarDayEvent(day));
  }

  @override
  Widget build(BuildContext context) => SectionScreen(
    title: S.of(context).activityLabel,
    child: BlocBuilder<HomeBloc, HomeState>(
      bloc: bloc,
      builder: (context, state) {
        if (state is! HomeLoadedState) {
          return const Center(child: CircularProgressIndicator());
        }
        final today = DateUtils.dateOnly(bloc.currentDay);
        final picked = _selectedDay;
        final selected = picked != null && !picked.isAfter(today) ? picked : today;
        final isToday = DateUtils.isSameDay(selected, today);
        return Column(
          children: [
            DailyDateBar(
              selected: selected,
              today: today,
              onDateChanged: _selectDate,
              identifier: 'activity-date-picker',
            ),
            Expanded(
              child: isToday
                  ? _buildList(context, state.userActivityList, today, false)
                  : BlocBuilder<CalendarDayBloc, CalendarDayState>(
                      bloc: locator<CalendarDayBloc>(),
                      builder: (context, historical) {
                        if (historical is! CalendarDayLoaded ||
                            !DateUtils.isSameDay(historical.selectedDay, selected)) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        return _buildList(context, historical.userActivityList, selected, true);
                      },
                    ),
            ),
          ],
        );
      },
    ),
  );

  Widget _buildList(BuildContext context, List<UserActivityEntity> activities,
      DateTime day, bool historical) {
    return ListView(
      key: PageStorageKey('activity-day-$day'),
      children: [
        ActivityVerticalList(
          day: historical ? day : DateTime.now(),
          title: S.of(context).activityLabel,
          userActivityList: activities,
          onItemLongPressedCallback: (context, activity) => _actions(context, activity, day, historical),
          onItemTappedCallback: (context, activity) => _edit(context, activity, day),
          onCopyActivityCallback: historical ? _copyToToday : null,
        ),
      ],
    );
  }

  void _refresh(HomeBloc home, CalendarDayBloc calendar) {
    if (!home.isClosed) home.add(const LoadItemsEvent());
    locator<DiaryBloc>().add(const LoadDiaryYearEvent());
    if (!calendar.isClosed) calendar.add(const RefreshCalendarDayEvent());
  }

  Future<void> _actions(BuildContext context, UserActivityEntity activity, DateTime day, bool historical) async {
    final home = bloc;
    final calendar = locator<CalendarDayBloc>();
    final stamp = ProfileStamp.now();
    final screenContext = this.context;
    if (historical) {
      final copy = await showDialog<bool>(
        context: context, builder: (_) => const CopyOrDeleteDialog(),
      );
      if (!mounted || !stamp.isCurrent || copy == null) return;
      if (copy) {
        await _copyToToday(activity);
        return;
      }
    }
    if (!screenContext.mounted || !stamp.isCurrent) return;
    final confirmed = await showDialog<bool>(
      context: screenContext, builder: (_) => const DeleteDialog(),
    );
    if (confirmed != true || !stamp.isCurrent) return;
    await withTrackedDayLockOnProfile(() async {
      await calendar.deleteUserActivityItem(screenContext, activity, day);
    }, startedOn: stamp);
    if (!stamp.isCurrent) return;
    _refresh(home, calendar);
    if (mounted) {
      ScaffoldMessenger.of(this.context).showSnackBar(SnackBar(content: Text(S.of(this.context).itemDeletedSnackbar)));
    }
  }

  Future<void> _edit(BuildContext context, UserActivityEntity activity, DateTime day) async {
    final home = bloc;
    final calendar = locator<CalendarDayBloc>();
    final stamp = ProfileStamp.now();
    final duration = await showDialog<double>(
      context: context, builder: (_) => EditActivityDialog(activityEntity: activity),
    );
    if (duration == null || !stamp.isCurrent) return;
    await withTrackedDayLockOnProfile(() async {
      await calendar.updateUserActivityItem(activity, duration, day);
    }, startedOn: stamp);
    if (!stamp.isCurrent) return;
    _refresh(home, calendar);
    if (mounted) {
      ScaffoldMessenger.of(this.context).showSnackBar(SnackBar(content: Text(S.of(this.context).itemUpdatedSnackbar)));
    }
  }

  Future<void> _copyToToday(UserActivityEntity entry) async {
    final activity = entry.physicalActivityEntity;
    final detail = locator<ActivityDetailBloc>();
    if (activity.isCustom) {
      final kcal = entry.effectiveBurnedKcal;
      await detail.persistActivity(kcal.toString(), kcal, activity, DateTime.now());
    } else {
      final user = await locator<GetUserUsecase>().getUserData();
      final kcal = METCalc.getTotalBurnedKcal(user, activity, entry.duration);
      await detail.persistActivity(entry.duration.toString(), kcal, activity, DateTime.now());
    }
    bloc.add(const LoadItemsEvent());
    locator<DiaryBloc>().add(const LoadDiaryYearEvent());
  }
}
