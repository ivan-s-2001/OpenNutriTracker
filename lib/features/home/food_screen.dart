import 'package:flutter/material.dart';
import 'package:opennutritracker/core/domain/usecase/get_config_usecase.dart';
import 'package:opennutritracker/core/presentation/widgets/content_width.dart';
import 'package:opennutritracker/core/presentation/widgets/add_item_bottom_sheet.dart';
import 'package:opennutritracker/core/presentation/widgets/demo_mode_banner.dart';
import 'package:opennutritracker/core/utils/locator.dart';
import 'package:opennutritracker/core/utils/meal_type_suggester.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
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
    return Scaffold(
      appBar: AppBar(
        title: Text(s.foodModuleLabel),
        actions: [
          Semantics(
            identifier: 'nav-you',
            child: IconButton(
              tooltip: s.youLabel,
              icon: const Icon(Icons.account_circle_outlined),
              onPressed: () => Navigator.of(context).pushNamed(NavigationOptions.profileRoute),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_isDemoData) const DemoModeBanner(),
          Expanded(child: ContentWidth(child: HomePage(
            selectedDate: _selectedDate,
            onDateChanged: (day) => setState(() => _selectedDate = day),
          ))),
        ],
      ),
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
          showActivityTracking: config.showActivityTracking,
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
