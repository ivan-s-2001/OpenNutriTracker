import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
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
    final target = targetKcal;
    final hasTarget = target != null && target.isFinite && target > 0;
    final exceeded = hasTarget && consumed > target;
    final energyColor = exceeded ? theme.colorScheme.error : palette.accent;
    final unit = EnergyDisplay.unitLabel(context);
    final gramFormat = NumberFormat('0.#', Localizations.localeOf(context).toString());
    String grams(double value) => value.isFinite
        ? '${gramFormat.format(value)} ${s.gramUnit}'
        : '—';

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
                  _MacroCell(label: s.proteinLabel, value: grams(protein), color: palette.protein),
                  _MacroCell(label: s.fatLabel, value: grams(fat), color: palette.fat),
                  _MacroCell(label: s.carbsLabel, value: grams(carbs), color: palette.carbs),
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

class _MacroCell extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _MacroCell({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final palette = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: text.titleMedium?.copyWith(color: palette.textStrong)),
        const SizedBox(height: Dimens.spacing4),
        Row(
          children: [
            Container(width: 6, height: 6, decoration: BoxDecoration(
              color: color, shape: BoxShape.circle,
            )),
            const SizedBox(width: Dimens.spacing4),
            Flexible(child: Text(label, style: text.bodySmall?.copyWith(color: palette.textMuted))),
          ],
        ),
      ],
    );
  }
}
