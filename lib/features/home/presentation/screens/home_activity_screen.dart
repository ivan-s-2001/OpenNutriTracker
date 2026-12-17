import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:opennutritracker/core/domain/entity/user_activity_entity.dart';
import 'package:opennutritracker/core/presentation/section_screen.dart';
import 'package:opennutritracker/core/presentation/widgets/activity_vertial_list.dart';
import 'package:opennutritracker/core/presentation/widgets/delete_dialog.dart';
import 'package:opennutritracker/core/presentation/widgets/edit_activity_dialog.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/generated/l10n.dart';

class HomeActivityScreen extends StatelessWidget {
  final HomeBloc bloc;
  const HomeActivityScreen({super.key, required this.bloc});

  @override
  Widget build(BuildContext context) => SectionScreen(
    title: S.of(context).activityLabel,
    child: BlocBuilder<HomeBloc, HomeState>(
      bloc: bloc,
      builder: (context, state) {
        if (state is! HomeLoadedState) {
          return const Center(child: CircularProgressIndicator());
        }
        return ListView(
          children: [
            ActivityVerticalList(
              day: bloc.currentDay,
              title: S.of(context).activityLabel,
              userActivityList: state.userActivityList,
              onItemLongPressedCallback: _delete,
              onItemTappedCallback: _edit,
            ),
          ],
        );
      },
    ),
  );

  Future<void> _delete(BuildContext context, UserActivityEntity activity) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => const DeleteDialog(),
    );
    if (confirmed != true || !context.mounted) return;
    await bloc.deleteUserActivityItem(activity);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(S.of(context).itemDeletedSnackbar)));
    }
  }

  Future<void> _edit(BuildContext context, UserActivityEntity activity) async {
    final duration = await showDialog<double>(
      context: context,
      builder: (_) => EditActivityDialog(activityEntity: activity),
    );
    if (duration == null || !context.mounted) return;
    await bloc.updateUserActivityItem(activity, duration);
    bloc.add(const LoadItemsEvent());
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(S.of(context).itemUpdatedSnackbar)));
    }
  }
}
