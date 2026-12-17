import 'package:opennutritracker/core/data/data_source/custom_meal_data_source.dart';
import 'package:opennutritracker/core/data/dbo/meal_dbo.dart';
import 'package:opennutritracker/core/data/repository/recipe_repository.dart';
import 'package:opennutritracker/core/domain/usecase/save_recipe_usecase.dart';
import 'package:opennutritracker/core/utils/food_library_codec.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';

class LibraryImportResult {
  final int imported;
  final int identical;
  final List<String> conflicts;
  const LibraryImportResult(this.imported, this.identical, this.conflicts);
}

class FoodLibraryTransfer {
  final CustomMealDataSource products;
  final RecipeRepository recipes;
  final SaveRecipeUseCase saveRecipe;
  const FoodLibraryTransfer(this.products, this.recipes, this.saveRecipe);

  FoodLibraryBundle exportAll() => FoodLibraryBundle(
    products: products.getAllCustomMeals().map(MealEntity.fromMealDBO).toList(),
    recipes: recipes.getAllRecipes(),
  );

  Future<LibraryImportResult> save(FoodLibraryBundle bundle) async {
    final existing = exportAll();
    final productKeys = existing.products.map(FoodLibraryCodec.productKey).toSet();
    final recipeKeys = existing.recipes.map(FoodLibraryCodec.recipeKey).toSet();
    final occupiedCodes = existing.products.map((p) => p.code).toSet();
    var added = 0;
    var identical = 0;
    final conflicts = <String>[];
    for (final p in bundle.products) {
      final key = FoodLibraryCodec.productKey(p);
      if (productKeys.contains(key)) { identical++; continue; }
      // Current Hive model uses barcode as identity. Never overwrite a
      // different food with the same barcode. A separate barcode column
      // is required to persist both variants as independent custom meals.
      if (occupiedCodes.contains(p.code)) { conflicts.add(p.name ?? ''); continue; }
      await products.saveCustomMeal(MealDBO.fromMealEntity(p));
      productKeys.add(key);
      occupiedCodes.add(p.code);
      added++;
    }
    for (final r in bundle.recipes) {
      final key = FoodLibraryCodec.recipeKey(r);
      if (recipeKeys.contains(key)) { identical++; continue; }
      await saveRecipe.save(r, totalWeightOverridden: true);
      recipeKeys.add(key);
      added++;
    }
    return LibraryImportResult(added, identical, conflicts);
  }
}
