import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/features/home/presentation/widgets/meal_nutrition_header.dart';
import 'package:opennutritracker/core/utils/calc/unit_calc.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/features/settings/presentation/widgets/kcal_goal_info_screen.dart';
import 'package:opennutritracker/features/home/presentation/widgets/log_water_dialog.dart';
import 'package:opennutritracker/generated/l10n.dart';

class DashboardWidget extends StatefulWidget {
  final double totalKcalDaily;
  final double totalKcalLeft;
  final double totalKcalSupplied;
  final double totalCarbsIntake;
  final double totalFatsIntake;
  final double totalProteinsIntake;
  final double totalCarbsGoal;
  final double totalFatsGoal;
  final double totalProteinsGoal;
  final bool showGoalInfo;
  final int? waterMl;
  final int? waterGoalMl;
  final bool usesImperialUnits;

  const DashboardWidget({
    super.key,
    required this.totalKcalSupplied,
    required this.totalKcalDaily,
    required this.totalKcalLeft,
    required this.totalCarbsIntake,
    required this.totalFatsIntake,
    required this.totalProteinsIntake,
    required this.totalCarbsGoal,
    required this.totalFatsGoal,
    required this.totalProteinsGoal,
    this.showGoalInfo = true,
    this.waterMl,
    this.waterGoalMl,
    this.usesImperialUnits = false,
  });

  @override
  State<DashboardWidget> createState() => _DashboardWidgetState();
}

class _DashboardWidgetState extends State<DashboardWidget> {
  void _openKcalGoalInfoScreen() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => const KcalGoalInfoScreen(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final hasGoal = widget.totalKcalDaily > 0;
    final remaining = EnergyDisplay.formatWithUnit(
      context, widget.totalKcalLeft.abs(),
    );
    final caption = hasGoal
        ? '${widget.totalKcalLeft < 0 ? s.energyTooMuchLabel : s.energyLeftLabel}: $remaining'
        : null;

    return MealNutritionHeader(
      compact: true,
      consumedKcal: widget.totalKcalSupplied,
      targetKcal: widget.totalKcalDaily,
      protein: widget.totalProteinsIntake,
      fat: widget.totalFatsIntake,
      carbs: widget.totalCarbsIntake,
      proteinTarget: widget.totalProteinsGoal,
      fatTarget: widget.totalFatsGoal,
      carbsTarget: widget.totalCarbsGoal,
      showMacros: true,
      energyIdentifier: 'home-kcal-gauge',
      energyHint: widget.showGoalInfo ? s.settingsKcalGoalInfoLabel : null,
      onEnergyTap: widget.showGoalInfo ? _openKcalGoalInfoScreen : null,
      energyCaption: caption,
      trailing: _WaterCircle(
        amountMl: widget.waterMl,
        goalMl: widget.waterGoalMl,
        imperial: widget.usesImperialUnits,
      ),
    );
  }
}

/// One functional progress ring, not an additional card or decorative border.
class _WaterCircle extends StatelessWidget {
  final int? amountMl;
  final int? goalMl;
  final bool imperial;

  const _WaterCircle({
    required this.amountMl,
    required this.goalMl,
    required this.imperial,
  });

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final palette = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    final amount = amountMl;
    final goal = goalMl;
    final unit = imperial ? s.flOzUnit : s.mlLabel;
    final editable = amount != null;
    int display(int ml) => imperial ? UnitCalc.mlToFlOz(ml.toDouble()).round() : ml;
    final currentText = amount == null ? '—' : '${display(amount)}';
    final targetText = amount != null && goal != null && goal > 0
        ? '/ ${display(goal)} $unit'
        : unit;
    final progress = amount != null && goal != null && goal > 0
        ? (amount / goal).clamp(0.0, 1.0).toDouble() : 0.0;
    void open() => showDialog<void>(
      context: context,
      builder: (_) => LogWaterDialog(usesImperialUnits: imperial),
    );

    return Semantics(
      identifier: 'home-water-chip',
      label: '${s.trendsWaterLabel}: $currentText $targetText',
      button: editable,
      onTap: editable ? open : null,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(40),
        onTap: editable ? open : null,
        child: SizedBox(
          width: 76,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: 68,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: CircularProgressIndicator(
                        key: const ValueKey('water-progress'),
                        value: progress,
                        strokeWidth: 4,
                        strokeCap: StrokeCap.round,
                        color: palette.protein,
                        backgroundColor: palette.surfaceMuted,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.water_drop_rounded, size: 12, color: palette.protein),
                            Text(currentText, style: text.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800, color: palette.textStrong,
                            )),
                            Text(targetText, style: text.labelSmall?.copyWith(
                              color: palette.textMuted,
                            )),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(child: Text(s.trendsWaterLabel, textAlign: TextAlign.center,
                    style: text.labelSmall?.copyWith(color: palette.textMuted))),
                  if (editable) const Icon(Icons.add_rounded, size: 14),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
