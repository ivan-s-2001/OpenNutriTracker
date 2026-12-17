import 'package:flutter/material.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/app_design.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/features/add_meal/presentation/add_meal_type.dart';
import 'package:opennutritracker/generated/l10n.dart';

/// One meal, independent of how many products it contains.
class MealSummaryCard extends StatelessWidget {
  final AddMealType type;
  final List<IntakeEntity> intakes;
  final double targetKcal;
  final bool showMealMacros;
  final VoidCallback onOpen;
  final VoidCallback? onAdd;
  final bool expanded;

  const MealSummaryCard({
    super.key,
    required this.type,
    required this.intakes,
    required this.targetKcal,
    required this.showMealMacros,
    required this.onOpen,
    this.onAdd,
    this.expanded = false,
  });

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final accent = theme.colorScheme.primary;
    final original = AppDesignTokens.of(context).isOriginal;
    final kcal = intakes.fold<double>(0, (sum, i) => sum + i.totalKcal);
    final protein = intakes.fold<double>(0, (sum, i) => sum + i.totalProteinsGram);
    final fat = intakes.fold<double>(0, (sum, i) => sum + i.totalFatsGram);
    final carbs = intakes.fold<double>(0, (sum, i) => sum + i.totalCarbsGram);
    final energy = targetKcal > 0
        ? '${EnergyDisplay.formatValue(context, kcal)} / ${EnergyDisplay.formatWithUnit(context, targetKcal)}'
        : EnergyDisplay.formatWithUnit(context, kcal);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing16, vertical: Dimens.spacing4),
      child: AppCard(
        borderRadius: Dimens.radiusM,
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                identifier: 'home-meal-${type.name}',
                button: true,
                expanded: expanded,
                child: InkWell(
                  onTap: onOpen,
                  child: Padding(
                    padding: const EdgeInsets.all(Dimens.spacing12),
                    child: Row(
                      children: [
              Container(
                padding: EdgeInsets.all(original ? Dimens.spacing12 : Dimens.spacing4),
                decoration: original ? BoxDecoration(color: accent.withValues(alpha: 0.12), borderRadius: Dimens.borderRadiusS) : null,
                child: Icon(type.getIntakeType().getIconData(), color: accent, size: 22),
              ),
              const SizedBox(width: Dimens.spacing12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(type.getTypeName(context), style: theme.textTheme.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text(energy, style: theme.textTheme.bodySmall?.copyWith(color: palette.textMuted)),
                    if (showMealMacros && intakes.isNotEmpty)
                      Text(
                        '${s.proteinLabelShort.toUpperCase()} ${protein.round()}  ${s.fatLabelShort.toUpperCase()} ${fat.round()}  ${s.carbsLabelShort.toUpperCase()} ${carbs.round()}',
                        style: theme.textTheme.bodySmall?.copyWith(color: palette.textMuted),
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: Dimens.spacing8),
              Icon(expanded ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: palette.textMuted),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (onAdd != null)
              Semantics(
                identifier: 'home-meal-add-${type.name}',
                child: IconButton(
                  tooltip: s.addToSectionLabel(type.getTypeName(context)),
                  onPressed: onAdd,
                  color: accent,
                  icon: const Icon(Icons.add_rounded),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
