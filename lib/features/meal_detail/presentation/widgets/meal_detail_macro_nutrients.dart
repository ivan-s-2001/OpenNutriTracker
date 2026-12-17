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
  final Color? progressColor;
  final double? target;
  final bool compact;
  final String? compactLabel;
  final int precision;

  const MealDetailMacroNutrients({
    super.key,
    required this.typeString,
    required this.value,
    this.color,
    this.progressColor,
    this.target,
    this.compact = false,
    this.compactLabel,
    this.precision = 0,
  });

  @override
  Widget build(BuildContext context) {

    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    if (compact) {
      final unit = S.of(context).gramUnit;
      final known = value != null && value!.isFinite;
      final amount = !known ? missingNutrientPlaceholder : precision == 0
          ? '${value!.round()}' : '${value!.roundToPrecision(precision)}';
      final hasTarget = target != null && target!.isFinite && target! > 0;
      final consumed = !known ? amount : '$amount $unit';
      final suffix = known && hasTarget ? ' / ${target!.round()}' : '';
      final fitCompact = MediaQuery.textScalerOf(context).scale(14) <= 18;
      Widget fit(Widget child) => fitCompact
          ? FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: child)
          : child;
      return Semantics(
        label: '$typeString: $consumed$suffix',
        excludeSemantics: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              compactLabel ?? typeString,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (hasTarget ? textTheme.bodyMedium : textTheme.bodySmall)?.copyWith(color: palette.textStrong),
            ),
            const SizedBox(height: 3),
            fit(Text.rich(
              TextSpan(
                text: consumed,
                style: (hasTarget ? textTheme.titleMedium : textTheme.titleSmall)?.copyWith(
                  color: !known ? palette.textMuted : hasTarget ? palette.textStrong : color ?? palette.textStrong,
                  fontWeight: FontWeight.w700,
                ),
                children: [
                  TextSpan(
                    text: suffix,
                    style: textTheme.bodySmall?.copyWith(
                      color: palette.textMuted,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            )),
            if (known && hasTarget) ...[
              const SizedBox(height: 4),
              LinearProgressIndicator(
                value: (value! / target!).clamp(0.0, 1.0).toDouble(),
                minHeight: 7,
                borderRadius: BorderRadius.circular(4),
                color: progressColor ?? color ?? palette.accent,
                backgroundColor: palette.surfaceMuted,
              ),
            ],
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
