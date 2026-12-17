import 'dart:convert';

import 'package:opennutritracker/core/domain/entity/recipe_entity.dart';
import 'package:opennutritracker/core/domain/entity/recipe_ingredient_entity.dart';
import 'package:opennutritracker/core/domain/usecase/compute_recipe_nutrition_usecase.dart';
import 'package:opennutritracker/core/utils/id_generator.dart';
import 'package:opennutritracker/core/utils/web_url.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_nutriments_entity.dart';
import 'package:opennutritracker/features/scanner/util/barcode_check_digit.dart';

/// Catalog transfer, not a diary import. Self-contained ingredient snapshots.
class FoodLibraryBundle {
  final List<MealEntity> products;
  final List<RecipeEntity> recipes;
  const FoodLibraryBundle({this.products = const [], this.recipes = const []});
}

class FoodLibraryCodec {
  static const qrPrefix = 'ONTLIB1:';
  static const _maxChars = 4 * 1024 * 1024;
  static const _maxEntries = 5000;
  static const _compute = _RecipeCalculator();
  static String encode(FoodLibraryBundle bundle, {bool pretty = true}) {
    final data = {
      'schemaVersion': 1,
      'products': bundle.products.map(productToJson).toList(),
      'recipes': bundle.recipes.map(recipeToJson).toList(),
    };
    return pretty ? const JsonEncoder.withIndent('  ').convert(data) : jsonEncode(data);
  }

  static FoodLibraryBundle decode(String input) {
    var text = input.trim();
    if (text.startsWith(qrPrefix)) text = text.substring(qrPrefix.length);
    if (text.length > _maxChars) throw const FormatException('Library is too large');
    final root = _object(jsonDecode(text), 'library');
    if (root['schemaVersion'] != 1) throw const FormatException('Unsupported schemaVersion');
    final products = _list(root['products'] ?? [], 'products');
    final recipes = _list(root['recipes'] ?? [], 'recipes');
    if (products.isEmpty && recipes.isEmpty) throw const FormatException('Empty library');
    return FoodLibraryBundle(
      products: [for (var i = 0; i < products.length; i++) _at('products[$i]', () => _product(products[i]))],
      recipes: [for (var i = 0; i < recipes.length; i++) _at('recipes[$i]', () => _recipe(recipes[i]))],
    );
  }

  static T _at<T>(String path, T Function() read) {
    try { return read(); } on FormatException catch (e) {
      throw FormatException('$path: ${e.message}');
    }
  }

  static Map<String, dynamic> _object(Object? value, String field) {
    if (value is! Map<String, dynamic>) throw FormatException('$field must be an object');
    return value;
  }

  static List<dynamic> _list(Object? value, String field) {
    if (value is! List || value.length > _maxEntries) throw FormatException('$field must be a bounded array');
    return value;
  }

  static String? _text(Object? value, String field, {bool required = false}) {
    if (value == null && !required) return null;
    if (value is! String || (required && value.trim().isEmpty)) {
      throw FormatException('$field must be a non-empty string');
    }
    return value.trim();
  }

  static double? _number(Object? value, String field, {bool positive = false, bool required = false}) {
    if (value == null && !required) return null;
    if (value is! num || !value.isFinite || value < 0 || (positive && value == 0)) {
      throw FormatException('$field must be a finite ${positive ? 'positive' : 'non-negative'} number');
    }
    return value.toDouble();
  }

  static Map<String, dynamic> nutritionToJson(MealNutrimentsEntity n) => {
    'kcal': n.energyKcal100,
    'protein': n.proteins100,
    'fat': n.fat100,
    'carbs': n.carbohydrates100,
    'sugars': n.sugars100,
    'fiber': n.fiber100,
    'saturatedFat': n.saturatedFat100,
    'monounsaturatedFat': n.monounsaturatedFat100,
    'polyunsaturatedFat': n.polyunsaturatedFat100,
    'transFat': n.transFat100,
    'cholesterol': n.cholesterol100,
    'sodium': n.sodium100,
    'potassium': n.potassium100,
    'magnesium': n.magnesium100,
    'calcium': n.calcium100,
    'iron': n.iron100,
    'zinc': n.zinc100,
    'phosphorus': n.phosphorus100,
    'vitaminA': n.vitaminA100,
    'vitaminC': n.vitaminC100,
    'vitaminD': n.vitaminD100,
    'vitaminB6': n.vitaminB6100,
    'vitaminB12': n.vitaminB12100,
    'niacin': n.niacin100,
  };

  static MealNutrimentsEntity _nutrition(Object? raw) {
    final n = _object(raw, 'nutritionPer100');
    final result = MealNutrimentsEntity(
      energyKcal100: _number(n['kcal'], 'kcal', required: true),
      proteins100: _number(n['protein'], 'protein'),
      fat100: _number(n['fat'], 'fat'),
      carbohydrates100: _number(n['carbs'], 'carbs'),
      sugars100: _number(n['sugars'], 'sugars'),
      fiber100: _number(n['fiber'], 'fiber'),
      saturatedFat100: _number(n['saturatedFat'], 'saturatedFat'),
      monounsaturatedFat100: _number(n['monounsaturatedFat'], 'monounsaturatedFat'),
      polyunsaturatedFat100: _number(n['polyunsaturatedFat'], 'polyunsaturatedFat'),
      transFat100: _number(n['transFat'], 'transFat'),
      cholesterol100: _number(n['cholesterol'], 'cholesterol'),
      sodium100: _number(n['sodium'], 'sodium'),
      potassium100: _number(n['potassium'], 'potassium'),
      magnesium100: _number(n['magnesium'], 'magnesium'),
      calcium100: _number(n['calcium'], 'calcium'),
      iron100: _number(n['iron'], 'iron'),
      zinc100: _number(n['zinc'], 'zinc'),
      phosphorus100: _number(n['phosphorus'], 'phosphorus'),
      vitaminA100: _number(n['vitaminA'], 'vitaminA'),
      vitaminC100: _number(n['vitaminC'], 'vitaminC'),
      vitaminD100: _number(n['vitaminD'], 'vitaminD'),
      vitaminB6100: _number(n['vitaminB6'], 'vitaminB6'),
      vitaminB12100: _number(n['vitaminB12'], 'vitaminB12'),
      niacin100: _number(n['niacin'], 'niacin'),
    );
    if (!isNutrimentsConsistent(result)) throw const FormatException('Inconsistent nutritionPer100');
    return result;
  }

  static String? _barcode(MealEntity m) {
    final code = m.code;
    return (m.source == MealSourceEntity.custom || m.source == MealSourceEntity.off) &&
        code != null && isValidBarcodeCheckDigit(code) ? code : null;
  }

  static Map<String, dynamic> productToJson(MealEntity m) => {
    'name': m.name,
    'brand': m.brands,
    'barcode': _barcode(m),
    'unit': m.isLiquid ? 'ml' : 'g',
    'packageQuantity': m.mealQuantity,
    'packageUnit': m.mealUnit,
    'imageUrl': m.mainImageUrl,
    'thumbnailImageUrl': m.thumbnailImageUrl,
    'url': m.url,
    'servingQuantity': m.servingQuantity,
    'servingUnit': m.servingUnit,
    'servingSize': m.servingSize,
    'nutritionPer100': nutritionToJson(m.nutriments),
  };

  static MealEntity _product(Object? raw) {
    final p = _object(raw, 'product');
    final barcode = _text(p['barcode'], 'barcode');
    if (barcode != null && !isValidBarcodeCheckDigit(barcode)) throw const FormatException('Invalid barcode');
    final unit = _text(p['unit'] ?? 'g', 'unit');
    if (unit != 'g' && unit != 'ml') throw const FormatException('unit must be g or ml');
    final packageUnit = _text(p['packageUnit'], 'packageUnit') ?? unit!;
    if (MealEntity.liquidUnits.contains(packageUnit) != (unit == 'ml') ||
        (!MealEntity.liquidUnits.contains(packageUnit) && !MealEntity.solidUnits.contains(packageUnit))) {
      throw const FormatException('packageUnit conflicts with nutrition basis');
    }
    final quantity = p['packageQuantity'];
    if (quantity != null && quantity is! String && quantity is! num) throw const FormatException('Invalid packageQuantity');
    final name = _text(p['name'], 'name', required: true)!;
    return MealEntity(
      code: barcode ?? IdGenerator.getUniqueID(),
      name: name,
      brands: _text(p['brand'], 'brand'),
      url: normalizeWebUrl(_text(p['url'], 'url')),
      mainImageUrl: normalizeWebUrl(_text(p['imageUrl'], 'imageUrl')),
      thumbnailImageUrl: normalizeWebUrl(_text(p['thumbnailImageUrl'], 'thumbnailImageUrl')),
      mealQuantity: quantity?.toString(),
      mealUnit: packageUnit,
      servingQuantity: _number(p['servingQuantity'], 'servingQuantity', positive: true),
      servingUnit: _text(p['servingUnit'], 'servingUnit'),
      servingSize: _text(p['servingSize'], 'servingSize'),
      nutriments: _nutrition(p['nutritionPer100']),
      source: MealSourceEntity.custom,
    );
  }

  static Map<String, dynamic> recipeToJson(RecipeEntity r) => {
    'name': r.name,
    'description': r.description,
    'tags': r.tags,
    'cookedWeight': r.totalWeightG,
    'servings': r.servingsCount,
    'ingredients': [
      for (final i in r.ingredients) {
        'amount': i.amount,
        'unit': i.unit,
        'product': productToJson(i.snapshotMeal),
      },
    ],
  };

  static RecipeEntity _recipe(Object? raw) {
    final r = _object(raw, 'recipe');
    final name = _text(r['name'], 'name', required: true)!;
    final weight = _number(r['cookedWeight'], 'cookedWeight', positive: true, required: true)!;
    final items = _list(r['ingredients'], 'ingredients');
    if (items.isEmpty) throw const FormatException('Recipe needs ingredients');
    final ingredients = [
      for (var i = 0; i < items.length; i++)
        _at('ingredients[$i]', () => _ingredient(items[i])),
    ];
    final servings = _number(r['servings'], 'servings', positive: true);
    if (servings != null && servings != servings.roundToDouble()) throw const FormatException('servings must be an integer');
    final now = DateTime.now();
    return RecipeEntity(
      id: IdGenerator.getUniqueID(),
      name: name,
      description: _text(r['description'], 'description'),
      tags: [for (final tag in _list(r['tags'] ?? [], 'tags')) _text(tag, 'tag', required: true)!],
      ingredients: ingredients,
      totalWeightG: weight,
      aggregatedNutrimentsPer100: _compute.value.compute(ingredients, totalWeightOverride: weight).perHundredG,
      createdAt: now,
      updatedAt: now,
      servingsCount: servings?.toInt(),
    );
  }

  static RecipeIngredientEntity _ingredient(Object? raw) {
    final i = _object(raw, 'ingredient');
    final p = _product(i['product']);
    final amount = _number(i['amount'], 'amount', required: true, positive: true)!;
    final unit = _text(i['unit'], 'unit', required: true)!;
    final scalable = unit == 'serving' && p.servingQuantity != null &&
        (p.isLiquid ? p.servingUnit == 'ml' : p.servingUnit == 'g');
    if (!scalable && !(p.isLiquid ? MealEntity.liquidUnits.contains(unit) : MealEntity.solidUnits.contains(unit))) {
      throw const FormatException('Ingredient unit must match product nutrition basis; no assumed density');
    }
    // Existing calculator's convertedAmountG represents the matching base
    // quantity (g or ml). With explicit cooked mass it scales nutrients
    // correctly without treating the volume as the final recipe weight.
    final converted = _compute.value.convertAmountToGrams(
      amount: amount, unit: unit, servingQuantityG: p.servingQuantity,
    );
    if (converted == null || !converted.isFinite || converted <= 0) throw const FormatException('Unsupported ingredient amount');
    return RecipeIngredientEntity(snapshotMeal: p, amount: amount, unit: unit, convertedAmountG: converted);
  }

  static String productKey(MealEntity m) => jsonEncode(productToJson(m)
    ..['name'] = m.name?.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ')
    ..['brand'] = m.brands?.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' '));
  static String recipeKey(RecipeEntity r) => jsonEncode(recipeToJson(r));
}

// Keep the existing calculator as the sole owner of recipe arithmetic.
class _RecipeCalculator {
  const _RecipeCalculator();
  ComputeRecipeNutritionUseCase get value => ComputeRecipeNutritionUseCase();
}
