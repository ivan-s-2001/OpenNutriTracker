import 'package:flutter/material.dart';
import 'package:opennutritracker/app/navigation/app_module.dart';
import 'package:opennutritracker/core/presentation/section_screen.dart';
import 'package:opennutritracker/core/utils/navigation_options.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:opennutritracker/features/home/food_screen.dart';
import 'package:opennutritracker/features/trends/presentation/trends_page.dart';
import 'package:opennutritracker/features/add_meal/presentation/add_meal_screen.dart';
import 'package:opennutritracker/features/add_meal/presentation/screens/bulk_add_screen.dart';
import 'package:opennutritracker/features/edit_meal/presentation/edit_meal_screen.dart';
import 'package:opennutritracker/features/fasting/presentation/fasting_screen.dart';
import 'package:opennutritracker/features/recipes/presentation/screens/import_recipe_scanner_screen.dart';
import 'package:opennutritracker/features/recipes/presentation/screens/recipe_builder_screen.dart';
import 'package:opennutritracker/features/recipes/presentation/screens/recipe_detail_screen.dart';
import 'package:opennutritracker/features/recipes/presentation/screens/recipes_page.dart';
import 'package:opennutritracker/features/home/presentation/screens/import_meal_scanner_screen.dart';
import 'package:opennutritracker/features/scanner/scanner_screen.dart';
import 'package:opennutritracker/features/meal_detail/meal_detail_screen.dart';

/// Food owns its screen builders. Existing feature implementations are reused
/// until their data and dependency boundaries can be moved safely.
final foodModule = AppModule(
  id: 'food',
  entryRoute: NavigationOptions.foodRoute,
  icon: Icons.restaurant_rounded,
  title: (context) => S.of(context).foodModuleLabel,
  routes: Map.unmodifiable(<String, WidgetBuilder>{
    NavigationOptions.foodRoute: (context) => const FoodScreen(),
    NavigationOptions.trendsRoute: (context) => SectionScreen(
      title: S.of(context).trendsLabel,
      child: const TrendsPage(),
    ),
    NavigationOptions.addMealRoute: (context) => const AddMealScreen(),
    NavigationOptions.bulkAddRoute: (context) => const BulkAddScreen(),
    NavigationOptions.scannerRoute: (context) => const ScannerScreen(),
    NavigationOptions.mealDetailRoute: (context) =>
        const MealDetailScreen(),
    NavigationOptions.editMealRoute: (context) => const EditMealScreen(),
    NavigationOptions.importMealScannerRoute: (context) =>
        const ImportMealScannerScreen(),
    NavigationOptions.recipesRoute: (context) => const RecipesPage(),
    NavigationOptions.recipeBuilderRoute: (context) =>
        const RecipeBuilderScreen(),
    NavigationOptions.recipeDetailRoute: (context) =>
        const RecipeDetailScreen(),
    NavigationOptions.importRecipeScannerRoute: (context) =>
        const ImportRecipeScannerScreen(),
    NavigationOptions.fastingRoute: (context) => const FastingScreen(),
  }),
);
