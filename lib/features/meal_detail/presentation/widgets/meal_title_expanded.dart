import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/meal_value_unit_text.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/core/utils/extensions.dart';

/// Product identity in normal scroll flow; long names and accessibility
/// text sizes are not shrunk to fit a fixed-height collapsing toolbar.
class MealTitleExpanded extends StatelessWidget {
  final MealEntity meal;
  final bool usesImperialUnits;

  const MealTitleExpanded({super.key, required this.meal, required this.usesImperialUnits});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    final brand = meal.brands?.trim();
    final quantity = meal.mealQuantity?.toLenientDoubleOrNull();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(meal.name ?? '?', style: text.titleLarge?.copyWith(
          color: palette.textStrong, fontWeight: FontWeight.w600,
        )),
        if (brand != null && brand.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(brand, style: text.bodyMedium?.copyWith(color: palette.textMuted)),
        ],
        if (quantity != null && quantity.isFinite && quantity > 0) ...[
          const SizedBox(height: 4),
          MealValueUnitText(
            value: quantity, meal: meal,
            usesImperialUnits: usesImperialUnits,
            textStyle: text.bodySmall?.copyWith(color: palette.textMuted),
          ),
        ],
        if (meal.machineTranslatedName) ...[
          const SizedBox(height: 4),
          Text(S.of(context).machineTranslatedNameHint,
            style: text.bodySmall?.copyWith(color: palette.textMuted)),
        ],
      ],
    );
  }
}
