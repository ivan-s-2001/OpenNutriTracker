import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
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

  void _openWaterDialog() {
    showDialog<void>(
      context: context,
      builder: (_) => LogWaterDialog(usesImperialUnits: widget.usesImperialUnits),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final palette = AppPalette.of(context);
    final hasGoal = widget.totalKcalDaily > 0;
    final exceeded = hasGoal && widget.totalKcalLeft < 0;
    final unit = EnergyDisplay.unitLabel(context);
    final energy = EnergyDisplay.formatValue(context, widget.totalKcalSupplied);
    final goal = EnergyDisplay.formatValue(context, widget.totalKcalDaily);
    final remaining = EnergyDisplay.formatValue(context, widget.totalKcalLeft.abs());
    final water = widget.waterMl;
    final waterGoal = widget.waterGoalMl;
    final waterUnit = widget.usesImperialUnits ? s.flOzUnit : s.mlLabel;
    int waterAmount(int ml) => widget.usesImperialUnits
        ? UnitCalc.mlToFlOz(ml.toDouble()).round() : ml;
    final waterText = water == null
        ? '—'
        : waterGoal != null && waterGoal > 0
            ? '${waterAmount(water)} / ${waterAmount(waterGoal)}'
            : '${waterAmount(water)}';

    Widget metric(String label, String value, Color color,
        {double? progress, Key? key}) => _Metric(
          key: key, label: label, value: value, color: color,
          progress: progress,
        );
    double? progress(double value, double target) =>
        target > 0 ? (value / target).clamp(0.0, 1.0).toDouble() : null;
    Widget macro(String label, double intake, double target, Color color) =>
        metric(label, target > 0 ? '${intake.round()} / ${target.round()} g'
            : '${intake.round()} g', color, progress: progress(intake, target));

    final calories = Semantics(
      identifier: 'home-kcal-gauge',
      label: hasGoal ? '$energy / $goal $unit' : '$energy $unit',
      hint: widget.showGoalInfo ? s.settingsKcalGoalInfoLabel : null,
      button: widget.showGoalInfo,
      excludeSemantics: true,
      onTap: widget.showGoalInfo ? _openKcalGoalInfoScreen : null,
      child: InkWell(
        borderRadius: Dimens.borderRadiusS,
        onTap: widget.showGoalInfo ? _openKcalGoalInfoScreen : null,
        child: metric(
          unit,
          hasGoal ? '$energy / $goal' : energy,
          exceeded ? Theme.of(context).colorScheme.error : palette.accent,
          key: const ValueKey('food-energy'),
          progress: progress(widget.totalKcalSupplied, widget.totalKcalDaily),
        ),
      ),
    );
    final balance = metric(
      exceeded ? s.energyTooMuchLabel : s.energyLeftLabel,
      hasGoal ? '$remaining $unit' : '—',
      exceeded ? Theme.of(context).colorScheme.error : palette.textStrong,
    );
    final hydration = Semantics(
      identifier: 'home-water-chip',
      button: water != null,
      label: '${s.trendsWaterLabel}: $waterText $waterUnit',
      excludeSemantics: true,
      onTap: water != null ? _openWaterDialog : null,
      child: InkWell(
        borderRadius: Dimens.borderRadiusS,
        onTap: water != null ? _openWaterDialog : null,
        child: _Metric(
          label: '${s.trendsWaterLabel} · $waterUnit',
          value: waterText,
          color: palette.protein,
          progress: water == null || waterGoal == null
              ? null : progress(water.toDouble(), waterGoal.toDouble()),
          action: water == null ? null : const Semantics(
            identifier: 'home-water-edit',
            child: Icon(Icons.add_rounded, size: 16),
          ),
        ),
      ),
    );
    final macros = [
      macro(s.proteinLabel, widget.totalProteinsIntake, widget.totalProteinsGoal, palette.protein),
      macro(s.fatLabel, widget.totalFatsIntake, widget.totalFatsGoal, palette.fat),
      macro(s.carbsLabel, widget.totalCarbsIntake, widget.totalCarbsGoal, palette.carbs),
    ];
    Widget row(List<Widget> children) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(width: Dimens.spacing12),
          Expanded(child: children[i]),
        ],
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Dimens.spacing16, vertical: Dimens.spacing4),
      child: AppCard(
        padding: const EdgeInsets.all(Dimens.spacing12),
        child: LayoutBuilder(builder: (context, constraints) {
          final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
          final available = constraints.maxWidth / scale;
          final cells = [calories, balance, hydration, ...macros];
          // ContentWidth caps the complete screen at 720 dp; allow one row
          // inside that cap when the text still has enough space.
          if (available >= 620) return row(cells);
          if (available < 245) {
            return Column(children: [
              for (var i = 0; i < cells.length; i += 2) ...[
                if (i > 0) const SizedBox(height: Dimens.spacing8),
                row(cells.sublist(i, i + 2)),
              ],
            ]);
          }
          return Column(children: [
            row([calories, balance, hydration]),
            const SizedBox(height: Dimens.spacing12),
            row(macros),
          ]);
        }),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final double? progress;
  final Widget? action;

  const _Metric({
    super.key,
    required this.label,
    required this.value,
    required this.color,
    this.progress,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text(label, style: text.labelSmall?.copyWith(color: palette.textMuted))),
            if (action != null) action!,
          ]),
          const SizedBox(height: 4),
          Text(value, style: text.titleSmall?.copyWith(
            color: color, fontWeight: FontWeight.w700,
          )),
          if (progress != null) ...[
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: progress,
              minHeight: 3,
              borderRadius: BorderRadius.circular(2),
              backgroundColor: palette.surfaceMuted,
              color: color,
            ),
          ],
        ],
      ),
    );
  }
}
