import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/tracked_day_entity.dart';
import 'package:opennutritracker/core/presentation/widgets/delete_dialog.dart';
import 'package:opennutritracker/core/presentation/section_screen.dart';
import 'package:opennutritracker/core/presentation/widgets/edit_dialog.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/features/add_meal/presentation/add_meal_type.dart';
import 'package:opennutritracker/features/home/presentation/bloc/home_bloc.dart';
import 'package:opennutritracker/features/home/presentation/widgets/intake_vertical_list.dart';
import 'package:opennutritracker/generated/l10n.dart';

/// Reads the same live HomeBloc as the dashboard, so adding/editing food
/// updates both surfaces. Never holds a stale copy of the meal list.
class HomeMealScreen extends StatelessWidget {
  final AddMealType type;
  final HomeBloc bloc;
  const HomeMealScreen({super.key, required this.type, required this.bloc});

  @override
  Widget build(BuildContext context) => SectionScreen(
    title: type.getTypeName(context),
    child: BlocBuilder<HomeBloc, HomeState>(
      bloc: bloc,
      builder: (context, state) {
        if (state is! HomeLoadedState) {
          return const Center(child: CircularProgressIndicator());
        }
        final (intakes, target) = switch (type) {
          AddMealType.breakfastType => (state.breakfastIntakeList, state.breakfastKcalTarget),
          AddMealType.lunchType => (state.lunchIntakeList, state.lunchKcalTarget),
          AddMealType.dinnerType => (state.dinnerIntakeList, state.dinnerKcalTarget),
          AddMealType.snackType => (state.snackIntakeList, state.snackKcalTarget),
        };
        return ListView(
          padding: const EdgeInsets.only(bottom: Dimens.spacing24),
          children: [
            IntakeVerticalList(
              day: bloc.currentDay,
              title: type.getTypeName(context),
              listIcon: type.getIntakeType().getIconData(),
              addMealType: type,
              intakeList: intakes,
              usesImperialUnits: state.usesImperialUnits,
              showMealMacros: state.showMealMacros,
              mealKcalTarget: target,
              detailMode: true,
              onDeleteIntakeCallback: _delete,
              onItemLongPressedCallback: _confirmDelete,
              onItemTappedCallback: _edit,
            ),
          ],
        );
      },
    ),
  );

  Future<void> _delete(IntakeEntity intake, TrackedDayEntity? _) async {
    await bloc.deleteIntakeItem(intake);
    bloc.add(const LoadItemsEvent());
  }

  Future<void> _confirmDelete(BuildContext context, IntakeEntity intake) async {
    final confirmed = await showDialog<bool>(
      context: context, builder: (_) => const DeleteDialog(),
    );
    if (confirmed != true || !context.mounted) return;
    await _delete(intake, null);
  }

  Future<void> _edit(BuildContext context, IntakeEntity intake, bool imperial) async {
    final amount = await showDialog<double>(
      context: context,
      builder: (_) => EditDialog(intakeEntity: intake, usesImperialUnits: imperial),
    );
    if (amount == null || !context.mounted) return;
    await bloc.updateIntakeItem(intake.id, {'amount': amount});
    bloc.add(const LoadItemsEvent());
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(S.of(context).itemUpdatedSnackbar)));
    }
  }
}
