import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/extensions.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/features/meal_detail/presentation/widgets/meal_detail_nutriments_table.dart';

class MealDetailMacroNutrients extends StatelessWidget {
  final String typeString;
  final double? value;
  final Color? color;
  final double? target;
  final bool compact;
  final String? compactLabel;

  const MealDetailMacroNutrients({
    super.key,
    required this.typeString,
    required this.value,
    this.color,
    this.target,
    this.compact = false,
    this.compactLabel,
  });

  @override
  Widget build(BuildContext context) {

    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    if (compact) {
      final unit = S.of(context).gramUnit;
      final amount = value == null ? missingNutrientPlaceholder : '${value!.round()}';
      final hasTarget = target != null && target!.isFinite && target! > 0;
      final suffix = value == null ? '' : hasTarget ? '/${target!.round()} $unit' : ' $unit';
      return Semantics(
        label: '$typeString: $amount$suffix',
        excludeSemantics: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(
              TextSpan(
                text: amount,
                style: textTheme.titleSmall?.copyWith(
                  color: value == null ? palette.textMuted : color ?? palette.textStrong,
                  fontWeight: FontWeight.w700,
                ),
                children: [TextSpan(text: suffix, style: textTheme.bodySmall?.copyWith(color: palette.textMuted))],
              ),
            ),
            const SizedBox(height: 2),
            Text(compactLabel ?? typeString, style: textTheme.bodySmall?.copyWith(color: palette.textMuted)),
          ],
        ),
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (color != null) ...[
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(height: Dimens.spacing8),
        ],
        Text(
          value == null
              ? missingNutrientPlaceholder
              : target != null && target!.isFinite && target! > 0
                  ? '${value!.round()} / ${target!.round()} g'
                  : '${value!.roundToPrecision(1)} g',
          textAlign: TextAlign.center,
          style: textTheme.titleLarge?.copyWith(
            color: value == null ? palette.textMuted : color ?? palette.textStrong,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: Dimens.spacing4),
        Text(
          typeString,
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(color: palette.textMuted),
        ),
      ],
    );
  }
}
