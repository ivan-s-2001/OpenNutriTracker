import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/app_design.dart';
import 'package:opennutritracker/core/styles/app_palette.dart';
import 'package:opennutritracker/core/presentation/widgets/app_header.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/presentation/widgets/content_width.dart';
import 'package:opennutritracker/core/presentation/widgets/add_item_bottom_sheet.dart';
import 'package:opennutritracker/core/presentation/widgets/demo_mode_banner.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/meal_type_suggester.dart';
import 'package:opennutritracker/features/home/home_page.dart';
import 'package:opennutritracker/generated/l10n.dart';

class FoodScreen extends StatefulWidget {
  const FoodScreen({super.key});

  @override
  State<FoodScreen> createState() => _FoodScreenState();
}

class _FoodScreenState extends State<FoodScreen> {
  bool _isDemoData = false;
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    _loadConfigDrivenUi();
  }

  Future<void> _loadConfigDrivenUi() async {
    final config = await locator<GetConfigUsecase>().getConfig();
    if (!mounted) return;
    setState(() => _isDemoData = config.isDemoData);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final palette = AppPalette.of(context);
    final design = AppDesignTokens.of(context);
    return Scaffold(
      appBar: appHeader(context, title: s.foodModuleLabel, showProfile: true,
        backgroundColor: design.todayTop(palette)),
      body: DecoratedBox(
        decoration: BoxDecoration(gradient: design.todayGradient(palette)),
        child: Column(
        children: [
          if (_isDemoData) const DemoModeBanner(),
          Expanded(child: ContentWidth(child: HomePage(
            selectedDate: _selectedDate,
            onDateChanged: (day) => setState(() => _selectedDate = day),
          ))),
        ],
      )),
      floatingActionButton: Semantics(
        identifier: 'fab-add-item',
        child: FloatingActionButton.extended(
          onPressed: () => _onFabPressed(context),
          tooltip: s.addLabel,
          icon: const Icon(Icons.add),
          label: Text(s.addLabel),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Future<void> _onFabPressed(BuildContext context) async {
    final config = await locator<GetConfigUsecase>().getConfig();
    if (!context.mounted) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      // A tall sheet (large font) stops below the status bar.
      useSafeArea: true,
      builder: (BuildContext context) {
        return AddItemBottomSheet(
          day: _selectedDate ?? DateTime.now(),
          showActivityTracking: false,
          usesImperialUnits: config.usesImperialFoodUnits,
          suggestedType: MealTypeSuggester.suggestFromTime(
            DateTime.now(),
            mealSharesPct: config.mealKcalSharesPct,
          ),
        );
      },
    );
  }
}
