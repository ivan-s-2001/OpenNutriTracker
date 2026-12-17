import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/extensions.dart';
import 'package:opennutritracker/features/meal_detail/presentation/widgets/meal_detail_nutriments_table.dart';

class MealDetailMacroNutrients extends StatelessWidget {
  final String typeString;
  final double? value;
  final Color? color;
  final double? target;
  final bool compact;

  const MealDetailMacroNutrients({
    super.key,
    required this.typeString,
    required this.value,
    this.color,
    this.target,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {

    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (color != null && !compact) ...[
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
          style: (compact ? textTheme.titleSmall : textTheme.titleLarge)?.copyWith(
            color: value == null ? palette.textMuted : color ?? palette.textStrong,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: compact ? 2 : Dimens.spacing4),
        Text(
          typeString,
          textAlign: TextAlign.center,
          style: (compact ? textTheme.bodySmall : textTheme.bodyMedium)?.copyWith(color: palette.textMuted),
        ),
      ],
    );
  }
}
