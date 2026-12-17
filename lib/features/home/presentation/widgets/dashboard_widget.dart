import 'package:animated_flip_counter/animated_flip_counter.dart';
import 'package:flutter/material.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/core/utils/calc/unit_calc.dart';
import 'package:opennutritracker/core/utils/energy_unit_provider.dart';
import 'package:opennutritracker/features/settings/presentation/widgets/kcal_goal_info_screen.dart';
import 'package:opennutritracker/features/home/presentation/widgets/log_water_dialog.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:provider/provider.dart';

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
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const KcalGoalInfoScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    double kcalValue = 0;
    double gaugeValue = 0;
    final usesKilojoules = context.watch<EnergyUnitProvider>().usesKilojoules;
    String kcalLabelText = usesKilojoules
        ? '${S.of(context).kjLabel} ${S.of(context).energyLeftLabel}'
        : S.of(context).kcalLeftLabel;

    if (widget.totalKcalDaily <= 0) {
      kcalValue = widget.totalKcalSupplied;
      kcalLabelText = usesKilojoules ? S.of(context).kjLabel : S.of(context).kcalLabel;
    } else if (widget.totalKcalLeft > widget.totalKcalDaily) {
      kcalValue = widget.totalKcalDaily;
      gaugeValue = 0;
    } else if (widget.totalKcalLeft < 0) {
      kcalValue = widget.totalKcalLeft.abs();
      gaugeValue = 1;
      kcalLabelText = usesKilojoules
          ? '${S.of(context).kjLabel} ${S.of(context).energyTooMuchLabel}'
          : S.of(context).kcalTooMuchLabel;
    } else {
      kcalValue = widget.totalKcalLeft;
      gaugeValue =
          (widget.totalKcalDaily - widget.totalKcalLeft) / widget.totalKcalDaily;
    }
    final displayValue = usesKilojoules ? UnitCalc.kcalToKj(kcalValue) : kcalValue;
    final displaySupplied = usesKilojoules
        ? UnitCalc.kcalToKj(widget.totalKcalSupplied)
        : widget.totalKcalSupplied;
    final displayGoal = usesKilojoules
        ? UnitCalc.kcalToKj(widget.totalKcalDaily)
        : widget.totalKcalDaily;

    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final progressColor = widget.totalKcalDaily > 0 && widget.totalKcalLeft < 0
        ? Theme.of(context).colorScheme.error
        : Theme.of(context).colorScheme.primary;

    final s = S.of(context);
    final water = widget.waterMl;
    final waterGoal = widget.waterGoalMl;
    final waterText = water == null
        ? '—'
        : widget.usesImperialUnits
            ? s.waterChipLabelFlOz(UnitCalc.mlToFlOz(water.toDouble()).round(),
                UnitCalc.mlToFlOz((waterGoal ?? 0).toDouble()).round())
            : s.waterChipLabel(water, waterGoal ?? 0);
    final gauge = Semantics(
                  identifier: 'home-kcal-gauge',
                  label: '${displayValue.round()} $kcalLabelText',
                  hint: widget.showGoalInfo ? S.of(context).settingsKcalGoalInfoLabel : null,
                  button: widget.showGoalInfo,
                  excludeSemantics: true,
                  // excludeSemantics strips the GestureDetector's semantic
                  // tap action along with the rest of the subtree, so the
                  // node needs its own onTap for screen readers to be able
                  // to activate the button it announces.
                  onTap: widget.showGoalInfo ? _openKcalGoalInfoScreen : null,
                  // Tapping the gauge opens the calorie-goal transparency
                  // screen, so the central number on the dashboard is one
                  // tap away from its full derivation.
                  child: Tooltip(
                    message: widget.showGoalInfo ? S.of(context).settingsKcalGoalInfoLabel : '',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: widget.showGoalInfo ? _openKcalGoalInfoScreen : null,
                      child: CircularPercentIndicator(
                        radius: 64,
                        lineWidth: 10,
                        percent: gaugeValue.clamp(0.0, 1.0),
                        animation: true,
                        // The dashboard's first-ever build of a session (a
                        // cold start, or landing on Home right after
                        // seeding/onboarding) must show the real value
                        // immediately — animating up from 0% every time
                        // reads as the data being wrong for a beat, not as
                        // a nice reveal. Later rebuilds (e.g. logging a
                        // meal) still animate from the old percent, since
                        // that's a real, visible change worth animating.
                        animateToInitialPercent: false,
                        animationDuration: 800,
                        curve: AppMotion.emphasized,
                        circularStrokeCap: CircularStrokeCap.round,
                        backgroundColor: palette.surfaceMuted,
                        progressColor: progressColor,
                        center: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedFlipCounter(
                              duration: const Duration(milliseconds: 800),
                              curve: AppMotion.emphasized,
                              value: displayValue.round(),
                              textStyle: textTheme.headlineSmall?.copyWith(height: 1, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 2),
                            Text(kcalLabelText, textAlign: TextAlign.center, style: textTheme.labelSmall?.copyWith(color: palette.textMuted)),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
    final summary = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _MiniStat(
          icon: Icons.restaurant_rounded,
          value: widget.totalKcalDaily > 0
              ? '${displaySupplied.round()} / ${displayGoal.round()}'
              : '${displaySupplied.round()}',
          label: usesKilojoules ? s.kjLabel : s.kcalLabel,
          color: palette.proteinColor,
        ),
        const SizedBox(height: Dimens.spacing8),
        Semantics(
          identifier: 'home-water-chip',
          button: water != null,
          child: InkWell(
            borderRadius: Dimens.borderRadiusM,
            onTap: water == null ? null : () => showDialog<void>(
              context: context,
              builder: (_) => LogWaterDialog(usesImperialUnits: widget.usesImperialUnits),
            ),
            child: _MiniStat(
              icon: Icons.water_drop_rounded,
              value: waterText,
              label: s.trendsWaterLabel,
              color: palette.accent,
              action: water == null ? null : const Semantics(
                identifier: 'home-water-edit',
                child: Icon(Icons.add_rounded, size: 20),
              ),
            ),
          ),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(Dimens.spacing16, Dimens.spacing4, Dimens.spacing16, Dimens.spacing4),
      child: AppCard(
        padding: const EdgeInsets.all(Dimens.spacing12),
        child: Column(
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 280 || MediaQuery.textScalerOf(context).scale(14) > 20) {
                  return Column(children: [
                    gauge,
                    const SizedBox(height: Dimens.spacing8),
                    summary,
                  ]);
                }
                return Row(children: [
                  gauge,
                  const SizedBox(width: Dimens.spacing12),
                  Expanded(child: summary),
                ]);
              },
            ),
            const SizedBox(height: Dimens.spacing12),
            Row(
            children: [
              Expanded(
                child: _MacroTile(
                  label: S.of(context).proteinLabel,
                  intake: widget.totalProteinsIntake,
                  goal: widget.totalProteinsGoal,
                  color: palette.protein,
                  palette: palette,
                ),
              ),
              const SizedBox(width: Dimens.spacing8),
              Expanded(
                child: _MacroTile(
                  label: S.of(context).fatLabel,
                  intake: widget.totalFatsIntake,
                  goal: widget.totalFatsGoal,
                  color: palette.fat,
                  palette: palette,
                ),
              ),
              const SizedBox(width: Dimens.spacing8),
              Expanded(
                child: _MacroTile(
                  label: S.of(context).carbsLabel,
                  intake: widget.totalCarbsIntake,
                  goal: widget.totalCarbsGoal,
                  color: palette.carbs,
                  palette: palette,
                ),
              ),
            ],
          ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final Widget? action;

  const _MiniStat({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: Dimens.spacing8),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: textTheme.labelSmall),
              Text(value, style: textTheme.titleSmall),
            ],
          )),
          if (action != null) action!,
        ],
      ),
    );
  }
}

class _MacroTile extends StatelessWidget {
  final String label;
  final double intake;
  final double goal;
  final Color color;
  final AppPalette palette;

  const _MacroTile({
    required this.label,
    required this.intake,
    required this.goal,
    required this.color,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final pct = (goal <= 0) ? 0.0 : (intake / goal).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 9, height: 9, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Flexible(child: Text(label, style: textTheme.labelMedium)),
            ],
          ),
          const SizedBox(height: Dimens.spacing4),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 5,
              backgroundColor: palette.surfaceMuted,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
          const SizedBox(height: Dimens.spacing4),
          Text(
            goal > 0 ? '${intake.toInt()}/${goal.toInt()} g' : '${intake.toInt()} g',
            style: textTheme.bodySmall?.copyWith(color: palette.textStrong, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
