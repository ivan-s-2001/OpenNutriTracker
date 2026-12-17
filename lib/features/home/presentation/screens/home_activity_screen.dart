import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:opennutritracker/core/domain/entity/user_activity_entity.dart';
import 'package:opennutritracker/core/domain/usecase/get_user_usecase.dart';
import 'package:opennutritracker/core/presentation/section_screen.dart';
import 'package:opennutritracker/core/presentation/widgets/activity_vertial_list.dart';
import 'package:opennutritracker/core/presentation/widgets/copy_or_delete_dialog.dart';
import 'package:opennutritracker/core/presentation/widgets/delete_dialog.dart';
import 'package:opennutritracker/core/presentation/widgets/edit_activity_dialog.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/calc/met_calc.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/features/activity_detail/presentation/bloc/activity_detail_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/calendar_day_bloc.dart';
import 'package:opennutritracker/features/diary/presentation/bloc/diary_bloc.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/generated/l10n.dart';

class HomeActivityScreen extends StatelessWidget {
  final HomeBloc bloc;
  final DateTime? selectedDay;
  const HomeActivityScreen({super.key, required this.bloc, this.selectedDay});

  @override
  Widget build(BuildContext context) => SectionScreen(
    title: S.of(context).activityLabel,
    child: BlocBuilder<HomeBloc, HomeState>(
      bloc: bloc,
      builder: (context, state) {
        if (state is! HomeLoadedState) {
          return const Center(child: CircularProgressIndicator());
        }
        final selected = selectedDay;
        if (selected == null) return _buildList(context, state.userActivityList);
        return BlocBuilder<CalendarDayBloc, CalendarDayState>(
          bloc: locator<CalendarDayBloc>(),
          builder: (context, historical) {
            if (historical is! CalendarDayLoaded ||
                !DateUtils.isSameDay(historical.selectedDay, selected)) {
              return const Center(child: CircularProgressIndicator());
            }
            return _buildList(context, historical.userActivityList);
          },
        );
      },
    ),
  );

  Widget _buildList(BuildContext context, List<UserActivityEntity> activities) {
    final day = selectedDay ?? DateUtils.dateOnly(bloc.currentDay);
    return ListView(
      children: [
        if (selectedDay != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing16, vertical: Dimens.spacing4),
            child: Text(MaterialLocalizations.of(context).formatFullDate(day)),
          ),
        ActivityVerticalList(
          day: selectedDay ?? DateTime.now(),
          title: S.of(context).activityLabel,
          userActivityList: activities,
          onItemLongPressedCallback: (context, activity) => _actions(context, activity, day),
          onItemTappedCallback: (context, activity) => _edit(context, activity, day),
          onCopyActivityCallback: selectedDay == null ? null : _copyToToday,
        ),
      ],
    );
  }

  void _refresh(DateTime day) {
    bloc.add(const LoadItemsEvent());
    locator<DiaryBloc>().add(const LoadDiaryYearEvent());
    if (selectedDay != null) locator<CalendarDayBloc>().add(LoadCalendarDayEvent(day));
  }

  Future<void> _actions(BuildContext context, UserActivityEntity activity, DateTime day) async {
    if (selectedDay != null) {
      final copy = await showDialog<bool>(
        context: context, builder: (_) => const CopyOrDeleteDialog(),
      );
      if (!context.mounted || copy == null) return;
      if (copy) {
        await _copyToToday(activity);
        return;
      }
    }
    final confirmed = await showDialog<bool>(
      context: context, builder: (_) => const DeleteDialog(),
    );
    if (confirmed != true || !context.mounted) return;
    await locator<CalendarDayBloc>().deleteUserActivityItem(context, activity, day);
    _refresh(day);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(S.of(context).itemDeletedSnackbar)));
    }
  }

  Future<void> _edit(BuildContext context, UserActivityEntity activity, DateTime day) async {
    final duration = await showDialog<double>(
      context: context, builder: (_) => EditActivityDialog(activityEntity: activity),
    );
    if (duration == null || !context.mounted) return;
    await locator<CalendarDayBloc>().updateUserActivityItem(activity, duration, day);
    _refresh(day);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(S.of(context).itemUpdatedSnackbar)));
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
