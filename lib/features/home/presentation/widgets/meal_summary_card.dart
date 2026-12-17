import 'package:flutter/material.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/features/add_meal/presentation/add_meal_type.dart';
import 'package:opennutritracker/generated/l10n.dart';

/// One meal surface, including its entries when expanded.
class MealSummaryCard extends StatelessWidget {
  final AddMealType type;
  final List<IntakeEntity> intakes;
  final double targetKcal;
  final bool showMealMacros;
  final VoidCallback onOpen;
  final VoidCallback? onAdd;
  final bool expanded;
  final Widget? body;

  const MealSummaryCard({
    super.key,
    required this.type,
    required this.intakes,
    required this.targetKcal,
    required this.showMealMacros,
    required this.onOpen,
    this.onAdd,
    this.expanded = false,
    this.body,
  });

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final kcal = intakes.fold<double>(0, (sum, i) => sum + i.totalKcal);
    final protein = intakes.fold<double>(0, (sum, i) => sum + i.totalProteinsGram);
    final fat = intakes.fold<double>(0, (sum, i) => sum + i.totalFatsGram);
    final carbs = intakes.fold<double>(0, (sum, i) => sum + i.totalCarbsGram);
    final name = type.getTypeName(context);
    final foodNames = intakes.map((i) => i.meal.name?.trim()).whereType<String>().where((name) => name.isNotEmpty).toList();
    final summary = foodNames.isEmpty ? '' : foodNames.length == 1
        ? foodNames.first : '${foodNames.first} · +${foodNames.length - 1}';
    final macros = '${s.proteinLabelShort.toUpperCase()} ${protein.round()}  ${s.fatLabelShort.toUpperCase()} ${fat.round()}  ${s.carbsLabelShort.toUpperCase()} ${carbs.round()}';
    final icon = switch (type) {
      AddMealType.breakfastType => Icons.free_breakfast_outlined,
      AddMealType.lunchType => Icons.lunch_dining_outlined,
      AddMealType.dinnerType => Icons.dinner_dining_outlined,
      AddMealType.snackType => Icons.cookie_outlined,
    };
    final energy = targetKcal > 0
        ? '${EnergyDisplay.formatValue(context, kcal)} / ${EnergyDisplay.formatWithUnit(context, targetKcal)}'
        : EnergyDisplay.formatWithUnit(context, kcal);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing16, vertical: Dimens.spacing4),
      child: AppCard(
        borderRadius: Dimens.radiusL,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Semantics(
                    identifier: 'home-meal-${type.name}',
                    container: true,
                    button: true,
                    expanded: expanded,
                    child: InkWell(
                      onTap: onOpen,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(padding: const EdgeInsets.only(top: 2), child: Icon(icon, size: 22, color: palette.accent)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(name, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                                  if (!expanded && summary.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(summary, maxLines: 1, overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodyMedium?.copyWith(color: palette.textMuted)),
                                  ],
                                  if (intakes.isNotEmpty || expanded) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      showMealMacros && intakes.isNotEmpty ? '$energy · $macros' : energy,
                                      style: theme.textTheme.bodySmall?.copyWith(color: palette.textMuted),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Icon(expanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                              color: palette.textMuted, size: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (onAdd != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 8, top: 2),
                    child: Semantics(
                      identifier: 'home-meal-add-${type.name}',
                      container: true,
                      child: TextButton(
                        onPressed: onAdd,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 36),
                          tapTargetSize: MaterialTapTargetSize.padded,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          backgroundColor: palette.accent.withValues(alpha: 0.09),
                          foregroundColor: palette.accent,
                          shape: const StadiumBorder(),
                        ),
                        child: Text(s.addLabel),
                      ),
                    ),
                  ),
              ],
            ),
            if (expanded && body != null) body!,
          ],
        ),
      ),
    );
  }
}
