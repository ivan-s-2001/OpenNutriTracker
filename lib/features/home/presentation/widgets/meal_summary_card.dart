import 'package:flutter/material.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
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

  const MealSummaryCard({
    super.key,
    required this.type,
    required this.intakes,
    required this.targetKcal,
    required this.showMealMacros,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final palette = theme.brightness == Brightness.dark ? AppPalette.dark : AppPalette.light;
    final accent = theme.colorScheme.primary;
    final kcal = intakes.fold<double>(0, (sum, i) => sum + i.totalKcal);
    final protein = intakes.fold<double>(0, (sum, i) => sum + i.totalProteinsGram);
    final fat = intakes.fold<double>(0, (sum, i) => sum + i.totalFatsGram);
    final carbs = intakes.fold<double>(0, (sum, i) => sum + i.totalCarbsGram);
    final energy = targetKcal > 0
        ? s.diaryMealKcalConsumedOfTarget(
            EnergyDisplay.formatValue(context, kcal),
            EnergyDisplay.formatValue(context, targetKcal),
          )
        : EnergyDisplay.formatWithUnit(context, kcal);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing16, vertical: Dimens.spacing4),
      child: Semantics(
        identifier: 'home-meal-${type.name}',
        button: true,
        child: AppCard(
          onTap: onOpen,
          borderRadius: Dimens.radiusM,
          padding: const EdgeInsets.all(Dimens.spacing12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(Dimens.spacing12),
                decoration: BoxDecoration(color: accent.withValues(alpha: 0.12), borderRadius: Dimens.borderRadiusS),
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
                        '${s.proteinLabelShort} ${protein.round()}  ${s.fatLabelShort} ${fat.round()}  ${s.carbsLabelShort} ${carbs.round()}',
                        style: theme.textTheme.bodySmall?.copyWith(color: palette.textMuted),
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: Dimens.spacing8),
              Icon(Icons.chevron_right_rounded, color: palette.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
