import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/features/meal_detail/presentation/widgets/meal_detail_macro_nutrients.dart';
import 'package:opennutritracker/generated/l10n.dart';

/// Compact nutrition overview for a dedicated meal screen. The page title
/// and meal actions are supplied by the existing screen and list.
class MealNutritionHeader extends StatelessWidget {
  final double consumedKcal;
  final double? targetKcal;
  final double protein;
  final double fat;
  final double carbs;
  final bool showMacros;
  final Widget trailing;

  const MealNutritionHeader({
    super.key,
    required this.consumedKcal,
    required this.targetKcal,
    required this.protein,
    required this.fat,
    required this.carbs,
    required this.showMacros,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final palette = AppPalette.of(context);
    final theme = Theme.of(context);
    final consumed = consumedKcal.isFinite ? consumedKcal : 0.0;
    final target = targetKcal ?? 0.0;
    final hasTarget = target.isFinite && target > 0;
    final exceeded = hasTarget && consumed > target;
    final energyColor = exceeded ? theme.colorScheme.error : palette.accent;
    final unit = EnergyDisplay.unitLabel(context);
    double? validGrams(double value) => value.isFinite ? value : null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Dimens.spacing16, Dimens.spacing8, Dimens.spacing16, Dimens.spacing12,
      ),
      child: AppCard(
        padding: const EdgeInsets.all(Dimens.spacing16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: palette.textStrong,
                      ),
                      children: [
                        TextSpan(text: EnergyDisplay.formatValue(context, consumed)),
                        TextSpan(
                          text: hasTarget
                              ? ' / ${EnergyDisplay.formatValue(context, target)} $unit'
                              : ' $unit',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: palette.textMuted,
                          ),
                        ),
                      ],
                    ),
                    key: const ValueKey('meal-header-energy'),
                  ),
                ),
                trailing,
              ],
            ),
            if (hasTarget) ...[
              const SizedBox(height: Dimens.spacing4),
              LinearProgressIndicator(
                value: (consumed / target).clamp(0.0, 1.0).toDouble(),
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
                backgroundColor: palette.surfaceMuted,
                color: energyColor,
              ),
            ],
            if (showMacros) ...[
              const SizedBox(height: Dimens.spacing16),
              LayoutBuilder(builder: (context, constraints) {
                final cells = [
                  MealDetailMacroNutrients(
                    typeString: s.proteinLabel,
                    value: validGrams(protein),
                    color: palette.protein,
                  ),
                  MealDetailMacroNutrients(
                    typeString: s.fatLabel,
                    value: validGrams(fat),
                    color: palette.fat,
                  ),
                  MealDetailMacroNutrients(
                    typeString: s.carbsLabel,
                    value: validGrams(carbs),
                    color: palette.carbs,
                  ),
                ];
                final stack = constraints.maxWidth < 220 ||
                    MediaQuery.textScalerOf(context).scale(14) > 21;
                if (stack) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [for (final cell in cells) Padding(
                      padding: const EdgeInsets.only(bottom: Dimens.spacing8),
                      child: cell,
                    )],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (int i = 0; i < cells.length; i++) ...[
                      if (i > 0) const SizedBox(width: Dimens.spacing8),
                      Expanded(child: cells[i]),
                    ],
                  ],
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}
