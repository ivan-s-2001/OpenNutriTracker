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
  final bool compact;
  final String? energyIdentifier;
  final VoidCallback? onEnergyTap;
  final String? energyHint;
  final String? energyCaption;
  final double? proteinTarget;
  final double? fatTarget;
  final double? carbsTarget;

  const MealNutritionHeader({
    super.key,
    required this.consumedKcal,
    required this.targetKcal,
    required this.protein,
    required this.fat,
    required this.carbs,
    required this.showMacros,
    required this.trailing,
    this.compact = false,
    this.energyIdentifier,
    this.onEnergyTap,
    this.energyHint,
    this.energyCaption,
    this.proteinTarget,
    this.fatTarget,
    this.carbsTarget,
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

    final energy = Text.rich(
      TextSpan(
        style: (compact ? theme.textTheme.headlineSmall : theme.textTheme.headlineMedium)?.copyWith(
          color: compact && exceeded ? theme.colorScheme.error : palette.textStrong,
          fontWeight: compact ? FontWeight.w700 : null,
        ),
        children: [
          TextSpan(text: EnergyDisplay.formatValue(context, consumed)),
          TextSpan(
            text: hasTarget
                ? ' / ${EnergyDisplay.formatValue(context, target)} $unit'
                : ' $unit',
            style: theme.textTheme.bodyMedium?.copyWith(color: palette.textMuted),
          ),
        ],
      ),
      key: const ValueKey('meal-header-energy'),
    );
    final progress = LinearProgressIndicator(
      key: const ValueKey('nutrition-energy-progress'),
      value: hasTarget ? (consumed / target).clamp(0.0, 1.0).toDouble() : 0,
      minHeight: compact ? 4 : 6,
      borderRadius: BorderRadius.circular(3),
      backgroundColor: palette.surfaceMuted,
      color: energyColor,
    );
    final energyContent = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        energy,
        if (compact && hasTarget) ...[
          const SizedBox(height: Dimens.spacing4),
          progress,
        ],
        if (!compact && energyCaption != null) ...[
          const SizedBox(height: Dimens.spacing4),
          Text(energyCaption!, style: theme.textTheme.bodySmall?.copyWith(
            color: exceeded ? theme.colorScheme.error : palette.textMuted,
          )),
        ],
      ],
    );
    final energyAction = energyIdentifier == null
        ? energyContent
        : Semantics(
            identifier: energyIdentifier,
            label: '${EnergyDisplay.formatValue(context, consumed)}'
                '${hasTarget ? ' / ${EnergyDisplay.formatValue(context, target)}' : ''} $unit'
                '${energyCaption == null ? '' : ', $energyCaption'}',
            hint: energyHint,
            button: onEnergyTap != null,
            onTap: onEnergyTap,
            excludeSemantics: true,
            child: InkWell(
              borderRadius: Dimens.borderRadiusS,
              onTap: onEnergyTap,
              child: energyContent,
            ),
          );

    final macros = LayoutBuilder(builder: (context, constraints) {
      final shortLabels = compact && constraints.maxWidth < 205;
      final cells = [
                  MealDetailMacroNutrients(
                    typeString: s.proteinLabel,
                    compactLabel: shortLabels ? s.proteinLabelShort.toUpperCase() : null,
                    value: validGrams(protein),
                    target: proteinTarget,
                    compact: compact,
                    color: palette.protein,
                  ),
                  MealDetailMacroNutrients(
                    typeString: s.fatLabel,
                    compactLabel: shortLabels ? s.fatLabelShort.toUpperCase() : null,
                    value: validGrams(fat),
                    target: fatTarget,
                    compact: compact,
                    color: palette.fat,
                  ),
                  MealDetailMacroNutrients(
                    typeString: s.carbsLabel,
                    compactLabel: shortLabels ? s.carbsLabelShort.toUpperCase() : null,
                    value: validGrams(carbs),
                    target: carbsTarget,
                    compact: compact,
                    color: palette.carbs,
                  ),
                ];
                final stack = constraints.maxWidth < (compact ? 140 : 220) ||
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
              });

    final header = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: energyAction),
        if (compact) const SizedBox(width: Dimens.spacing12),
        trailing,
      ],
    );
    final regularLayout = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        header,
        if (!compact && hasTarget) ...[
          const SizedBox(height: Dimens.spacing4),
          progress,
        ],
        if (showMacros) ...[
          SizedBox(height: compact ? Dimens.spacing8 : Dimens.spacing16),
          macros,
        ],
      ],
    );

    return Padding(
      padding: compact
          ? const EdgeInsets.symmetric(horizontal: Dimens.spacing16, vertical: Dimens.spacing4)
          : const EdgeInsets.fromLTRB(
              Dimens.spacing16, Dimens.spacing8, Dimens.spacing16, Dimens.spacing12,
            ),
      child: AppCard(
        padding: EdgeInsets.all(compact ? Dimens.spacing12 : Dimens.spacing16),
        child: compact
            ? LayoutBuilder(builder: (context, constraints) {
                final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
                // Keep the entire nutrition summary left of the water ring
                // on ordinary phone widths. Large text / very narrow screens
                // retain the same header with macros on a separate line.
                if (constraints.maxWidth / scale < 252 || scale > 1.3) return regularLayout;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        energyAction,
                        if (showMacros) ...[
                          const SizedBox(height: Dimens.spacing8),
                          macros,
                        ],
                      ],
                    )),
                    const SizedBox(width: Dimens.spacing8),
                    trailing,
                  ],
                );
              })
            : regularLayout,
      ),
    );
  }
}
