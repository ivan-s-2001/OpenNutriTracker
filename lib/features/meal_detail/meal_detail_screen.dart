import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:intl/intl.dart';
import 'package:opennutritracker/core/utils/calc/unit_calc.dart';
import 'package:opennutritracker/core/presentation/widgets/app_card.dart';
import 'package:opennutritracker/core/presentation/widgets/app_header.dart';
import 'package:opennutritracker/core/presentation/widgets/content_width.dart';
import 'package:opennutritracker/core/presentation/widgets/image_full_screen.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/utils/energy_display.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/demo/unsplash_attribution.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/features/add_meal/presentation/log_tray.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/add_meal/presentation/widgets/favourite_toggle_button.dart';
import 'package:opennutritracker/features/edit_meal/presentation/edit_meal_screen.dart';
import 'package:opennutritracker/features/meal_detail/presentation/bloc/meal_detail_bloc.dart';
import 'package:opennutritracker/features/meal_detail/presentation/widgets/daily_kcal_overview.dart';
import 'package:opennutritracker/features/meal_detail/presentation/widgets/meal_detail_bottom_sheet.dart';
import 'package:opennutritracker/features/meal_detail/presentation/widgets/meal_detail_macro_nutrients.dart';
import 'package:opennutritracker/features/meal_detail/presentation/widgets/meal_detail_nutriments_table.dart';
import 'package:opennutritracker/features/meal_detail/presentation/widgets/meal_info_button.dart';
import 'package:opennutritracker/features/meal_detail/presentation/widgets/meal_placeholder.dart';
import 'package:opennutritracker/features/meal_detail/presentation/widgets/meal_title_expanded.dart';
import 'package:opennutritracker/features/meal_detail/presentation/widgets/off_disclaimer.dart';
import 'package:opennutritracker/generated/l10n.dart';

class MealDetailScreen extends StatefulWidget {
  const MealDetailScreen({super.key});

  @override
  State<MealDetailScreen> createState() => _MealDetailScreenState();
}

class _MealDetailScreenState extends State<MealDetailScreen> {
  static const String _initialQuantityMetric = '100';
  static const String _initialQuantityImperial = '1';

  final log = Logger('ItemDetailScreen');

  late MealDetailBloc _mealDetailBloc;

  late MealEntity meal;
  late DateTime _day;
  late IntakeTypeEntity intakeTypeEntity;

  final quantityTextController = TextEditingController();
  late bool _usesImperialUnits;
  LogTray? _logTray;
  bool _showMicronutrients = false;
  // #1126: preloaded from `ConfigEntity.defaultToRawFoodUnits`. False keeps
  // the pre-existing "serving wins whenever one exists" default; true
  // steers `_applyInitialSelection` to grams/oz (or ml/fl oz) instead.
  bool _defaultToRawFoodUnits = false;

  String _initialUnit = "";
  String _initialQuantity = "";

  // Set on the first didChangeDependencies pass, which is the only one that
  // reads the route arguments and requests hydration (see there).
  bool _argumentsRead = false;
  bool _userChangedSelection = false;

  /// True while `_applyInitialSelection` is running. The bottom sheet's
  /// text-change listener echoes every write to `quantityTextController`
  /// back through [onQuantityOrUnitChanged], including the ones this
  /// method makes itself, and its `widget.selectedUnit` is the last
  /// rendered value — not the unit we're currently switching to. Without
  /// this guard the echo would (a) dispatch a stale-unit UpdateKcalEvent
  /// on top of the explicit one below, (b) flip [_userChangedSelection]
  /// to true although nobody touched anything, and (c) trigger an unnecessary UI update.
  bool _applyingInitialSelection = false;

  @override
  void initState() {
    _mealDetailBloc = locator<MealDetailBloc>();
    _loadDetailPreferences();
    super.initState();
  }

  @override
  void dispose() {
    quantityTextController.dispose();
    super.dispose();
  }

  Future<void> _loadDetailPreferences() async {
    final config = await locator<GetConfigUsecase>().getConfig();
    if (!mounted) return;
    final wasSelectionInitialised = _initialUnit != "";
    setState(() {
      _showMicronutrients = config.showMicronutrients;
      _defaultToRawFoodUnits = config.defaultToRawFoodUnits;
    });
    // #1126: the config read is async, so `_applyInitialSelection` may have
    // already run with the fallback default of "prefer serving". Re-pick
    // if the user hasn't touched selection yet, so opting into raw units
    // still switches the very first render's dropdown to grams/oz.
    if (wasSelectionInitialised &&
        _defaultToRawFoodUnits &&
        !_userChangedSelection) {
      _initialUnit = "";
      _initialQuantity = "";
      _applyInitialSelection();
    }
  }

  @override
  void didChangeDependencies() {
    // `ModalRoute.of` re-runs this whenever a route is pushed over or popped
    // off this screen — the unit dropdown's own menu included — so the
    // arguments are read once. Re-reading `meal` on every pass handed the
    // thin search hit back to the sheet the moment the dropdown opened,
    // after hydration had already swapped in the full record: the serving
    // entry the user then tapped was no longer in the rebuilt list and the
    // button went blank (#1216).
    if (!_argumentsRead) {
      final args =
          ModalRoute.of(context)?.settings.arguments
              as MealDetailScreenArguments;
      meal = args.mealEntity;
      _day = args.day;
      intakeTypeEntity = args.intakeTypeEntity;
      _usesImperialUnits = args.usesImperialUnits;
      _logTray = args.logTray;
      _argumentsRead = true;

      // Thin OFF search results get hydrated to the full product record
      // (serving fields + micronutrients) once, in the background; the
      // listener in build() swaps the displayed meal in when it arrives.
      _mealDetailBloc.add(HydrateMealEvent(meal));
    }

    _mealDetailBloc.add(LoadDailyTotalsEvent(_day));

    _applyInitialSelection();

    super.didChangeDependencies();
  }

  /// Pick the default unit and quantity from the meal's shape. Serving-based
  /// meals default to 1 serving; otherwise to 100 g/ml (or 1 oz/fl oz in
  /// imperial). Guarded so it only runs while the user hasn't chosen yet, and
  /// re-run after hydration reveals serving values.
  void _applyInitialSelection() {
    // #1126: when the user has opted into raw units in Settings, the
    // scalable-serving branch is skipped so grams/oz (or ml/fl oz)
    // becomes the very first render's default. `hasScalableServing`
    // stays the classifier — a record with no parseable serving still
    // falls through to weight/volume the same way it always did.
    final preferServing =
        meal.scalableServingQuantity != null && !_defaultToRawFoodUnits;

    _applyingInitialSelection = true;
    try {
      if (_initialUnit == "") {
        // `scalableServingQuantity`, not `hasServingValues` (#629): the latter
        // is true for a record whose serving is unparseable text, and nothing
        // can scale those — they defaulted to "1 serving" and logged 1 g.
        if (preferServing) {
          _initialUnit = UnitDropdownItem.serving.toString();
        } else if (meal.isLiquid) {
          _initialUnit = _usesImperialUnits
              ? UnitDropdownItem.flOz.toString()
              : UnitDropdownItem.ml.toString();
        } else if (meal.isSolid) {
          _initialUnit = _usesImperialUnits
              ? UnitDropdownItem.oz.toString()
              : UnitDropdownItem.g.toString();
        } else {
          _initialUnit = UnitDropdownItem.gml.toString();
        }
        _mealDetailBloc.add(
          UpdateKcalEvent(meal: meal, selectedUnit: _initialUnit),
        );
      }

      if (_initialQuantity == "") {
        // Gated the same way as the unit above, so a bare "1" can never end
        // up beside a weight unit.
        if (preferServing) {
          _initialQuantity = "1";
          quantityTextController.text = "1";
        } else if (_usesImperialUnits) {
          _initialQuantity = _initialQuantityImperial;
          quantityTextController.text = _initialQuantityImperial;
        } else {
          _initialQuantity = _initialQuantityMetric;
          quantityTextController.text = _initialQuantityMetric;
        }
        // The unit rides along, not just the quantity: on the re-pick after
        // hydration the bottom sheet is already listening to the controller,
        // and the write above echoes back through onQuantityOrUnitChanged
        // with the unit the sheet last rendered (#1216). That echo is also
        // what `_applyingInitialSelection` makes `onQuantityOrUnitChanged`
        // ignore, so neither the stale unit nor the phantom
        // `_userChangedSelection` flip nor the scroll reaches the screen.
        _mealDetailBloc.add(
          UpdateKcalEvent(
            meal: meal,
            totalQuantity: quantityTextController.text,
            selectedUnit: _initialUnit,
          ),
        );
      }
    } finally {
      _applyingInitialSelection = false;
    }
  }

  /// Apply the hydrated full product to the screen. If the user hasn't touched
  /// the quantity/unit yet, re-pick the defaults (so serving becomes the
  /// default now that serving data exists); otherwise just recompute totals
  /// against the fuller nutriments while keeping the user's selection.
  void _onMealHydrated(MealEntity full) {
    setState(() => meal = full);
    if (_userChangedSelection) {
      _mealDetailBloc.add(
        UpdateKcalEvent(
          meal: meal,
          totalQuantity: quantityTextController.text,
          selectedUnit: _mealDetailBloc.state.selectedUnit,
        ),
      );
    } else {
      _initialUnit = "";
      _initialQuantity = "";
      _applyInitialSelection();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<MealDetailBloc, MealDetailState>(
      bloc: _mealDetailBloc,
      listenWhen: (prev, curr) =>
          curr.hydratedMeal != null && curr.hydratedMeal != prev.hydratedMeal,
      listener: (context, state) => _onMealHydrated(state.hydratedMeal!),
      child: Scaffold(
        appBar: appHeader(
          context,
          title: S.of(context).nutritionInfoLabel,
          actions: [
            FavouriteToggleButton(
              meal: meal,
              semanticsIdentifier: 'meal-detail-favourite',
            ),
            Semantics(
              identifier: 'meal-detail-edit',
              child: IconButton(
                tooltip: S.of(context).editMealLabel,
                onPressed: () => Navigator.of(context).pushNamed(
                  NavigationOptions.editMealRoute,
                  arguments: EditMealScreenArguments(
                    _day, meal, intakeTypeEntity, _usesImperialUnits,
                    logTray: _logTray,
                  ),
                ),
                icon: const Icon(Icons.edit_rounded),
              ),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: ContentWidth(
            child: LayoutBuilder(builder: (context, constraints) {
              // Reserve actual layout space for the editor instead of
              // covering the nutrition list with a persistent bottom sheet.
              // On a short viewport (including the keyboard) both regions
              // remain scrollable.
              final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
              return Column(
                children: [
                  Expanded(
                    child: BlocBuilder<MealDetailBloc, MealDetailState>(
                      bloc: _mealDetailBloc,
                      builder: (context, state) {
                        if (state is! MealDetailInitial) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        return ValueListenableBuilder<TextEditingValue>(
                          valueListenable: quantityTextController,
                          builder: (context, input, _) {
                            final raw = double.tryParse(input.text.replaceAll(',', '.'));
                            final valid = raw != null && raw.isFinite && raw > 0 && raw <= 10000;
                            return _getLoadedContent(
                              context,
                              valid ? state.totalQuantityConverted : '',
                              valid ? state.totalKcal : double.nan,
                              valid ? state.totalCarbs : double.nan,
                              valid ? state.totalFat : double.nan,
                              valid ? state.totalProtein : double.nan,
                              state.dayKcalConsumed,
                              state.dayKcalGoal,
                              state.isHydrating,
                            );
                          },
                        );
                      },
                    ),
                  ),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: constraints.maxHeight * (keyboard ? 0.85 : 0.62),
                    ),
                    child: SingleChildScrollView(
                      key: const ValueKey('meal-detail-editor-scroll'),
                      primary: false,
                      child: BlocSelector<MealDetailBloc, MealDetailState, String>(
                        bloc: _mealDetailBloc,
                        selector: (state) => state.selectedUnit,
                        builder: (context, selectedUnit) => MealDetailBottomSheet(
                          product: meal,
                          day: _day,
                          intakeTypeEntity: intakeTypeEntity,
                          selectedUnit: selectedUnit,
                          usesImperialUnits: _usesImperialUnits,
                          mealDetailBloc: _mealDetailBloc,
                          quantityTextController: quantityTextController,
                          onQuantityOrUnitChanged: onQuantityOrUnitChanged,
                          logTray: _logTray,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _getLoadedContent(
    BuildContext context,
    String totalQuantity,
    double totalKcal,
    double totalCarbs,
    double totalFat,
    double totalProtein,
    double dayKcalConsumed,
    double dayKcalGoal,
    bool isHydrating,
  ) {
    final palette = AppPalette.of(context);
    final text = Theme.of(context).textTheme;
    final imageUrl = meal.mainImageUrl?.trim();
    final amount = double.tryParse(totalQuantity.replaceAll(',', '.'));

    final s = S.of(context);
    // The bloc returns grams/ml, not the raw input (servings or oz).
    // Display the converted amount with a real, localized unit.
    String amountLabel(double base) {
      final imperial = _usesImperialUnits;
      final liquid = meal.isLiquid;
      final solid = meal.isSolid;
      final displayed = imperial && liquid ? UnitCalc.mlToFlOz(base)
          : imperial && solid ? UnitCalc.gToOz(base) : base;
      final unit = liquid ? (imperial ? s.flOzUnit : s.milliliterUnit)
          : solid ? (imperial ? s.ozUnit : s.gramUnit) : s.gramMilliliterUnit;
      return '${NumberFormat('0.##', Localizations.localeOf(context).toString()).format(displayed)} $unit';
    }
    final cells = [
      MealDetailMacroNutrients(
        typeString: s.proteinLabel,
        value: meal.nutriments.proteins100 == null ? null : totalProtein,
        color: palette.protein,
        compact: true,
        precision: 1,
      ),
      MealDetailMacroNutrients(
        typeString: s.fatLabel,
        value: meal.nutriments.fat100 == null ? null : totalFat,
        color: palette.fat,
        compact: true,
        precision: 1,
      ),
      MealDetailMacroNutrients(
        typeString: s.carbsLabel,
        value: meal.nutriments.carbohydrates100 == null ? null : totalCarbs,
        color: palette.carbs,
        compact: true,
        precision: 1,
      ),
    ];
    return ListView(
      primary: false,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      children: [
        AppCard(
          key: const ValueKey('meal-detail-summary'),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: MealTitleExpanded(
                    meal: meal, usesImperialUnits: _usesImperialUnits,
                  )),
                  if (imageUrl != null && imageUrl.isNotEmpty) ...[
                    const SizedBox(width: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: GestureDetector(
                        onTap: () => Navigator.of(context).pushNamed(
                          NavigationOptions.imageFullScreenRoute,
                          arguments: ImageFullScreenArguments(imageUrl),
                        ),
                        child: Hero(
                          tag: ImageFullScreen.fullScreenHeroTag,
                          child: CachedNetworkImage(
                            width: 76,
                            height: 76,
                            cacheManager: locator<CacheManager>(),
                            imageUrl: imageUrl,
                            fit: BoxFit.cover,
                            placeholder: (_, _) => const SizedBox.square(dimension: 76, child: MealPlaceholder()),
                            errorWidget: (_, _, _) => const SizedBox.square(dimension: 76, child: MealPlaceholder()),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              UnsplashCreditLine(imageUrl: meal.mainImageUrl),
              const SizedBox(height: 16),
              Text(
                meal.nutriments.energyKcal100 == null || !totalKcal.isFinite
                    ? missingNutrientPlaceholder
                    : EnergyDisplay.formatWithUnit(context, totalKcal),
                style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              if (amount != null && amount.isFinite && amount >= 0)
                Text(amountLabel(amount), key: const ValueKey('meal-detail-base-amount'),
                  style: text.bodySmall?.copyWith(color: palette.textMuted)),
              const SizedBox(height: 12),
              LayoutBuilder(builder: (context, constraints) {
                if (constraints.maxWidth < 210 || MediaQuery.textScalerOf(context).scale(14) > 21) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [for (final cell in cells) Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: cell,
                    )],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (int index = 0; index < cells.length; index++) ...[
                      if (index > 0) const SizedBox(width: 8),
                      Expanded(child: cells[index]),
                    ],
                  ],
                );
              }),
              if (isHydrating) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(minHeight: 2),
              ],
            ],
          ),
        ),
        if (dayKcalGoal > 0 && totalKcal.isFinite && meal.nutriments.energyKcal100 != null) ...[
          const SizedBox(height: 8),
          AppCard(child: DailyKcalOverview(
            dayKcalConsumed: dayKcalConsumed,
            dayKcalGoal: dayKcalGoal,
            currentSelectionKcal: totalKcal,
          )),
        ],
        const SizedBox(height: 16),
        MealDetailNutrimentsTable(
          product: meal,
          usesImperialUnits: _usesImperialUnits,
          servingQuantity: meal.servingQuantity,
          servingUnit: meal.servingUnit,
          showMicronutrients: _showMicronutrients,
        ),
        const SizedBox(height: 16),
        MealInfoButton(url: meal.url, source: meal.source, backendSource: meal.backendSource),
        if (meal.source == MealSourceEntity.off) ...[
          const SizedBox(height: 16),
          const OffDisclaimer(),
        ],
      ],
    );
  }

  void onQuantityOrUnitChanged(String? quantityString, String? unit) {
    if (quantityString == null || unit == null) {
      return;
    }
    if (_applyingInitialSelection) {
      // Echo from `_applyInitialSelection`'s own controller.text write;
      // that method dispatches an authoritative UpdateKcalEvent itself.
      // Treating this as a user edit would collapse the app bar on open
      // via `_scrollToCalorieText` and record a phantom selection.
      return;
    }
    _userChangedSelection = true;
    _mealDetailBloc.add(
      UpdateKcalEvent(
        meal: meal,
        totalQuantity: quantityString,
        selectedUnit: unit,
      ),
    );
  }
}

class MealDetailScreenArguments {
  final MealEntity mealEntity;
  final IntakeTypeEntity intakeTypeEntity;
  final DateTime day;
  final bool usesImperialUnits;

  /// The add-food screen's "To log" list. With one, the button adds the food
  /// to it and returns there instead of logging.
  final LogTray? logTray;

  MealDetailScreenArguments(
    this.mealEntity,
    this.intakeTypeEntity,
    this.day,
    this.usesImperialUnits, {
    this.logTray,
  });
}

