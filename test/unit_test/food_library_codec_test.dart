import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/utils/food_library_codec.dart';

void main() {
  const input = '{"schemaVersion":1,"products":[{"name":"Milk","barcode":"4006381333931","unit":"ml","nutritionPer100":{"kcal":52.5,"protein":3,"fat":2.5,"carbs":4.7,"calcium":120,"vitaminB12":0.41,"fiber":0}}],"recipes":[{"name":"Soup","cookedWeight":400,"ingredients":[{"amount":200,"unit":"g","product":{"name":"Potato","unit":"g","nutritionPer100":{"kcal":80,"protein":2,"fiber":1.8,"vitaminC":12}}}]}]}';
  test('round trip preserves extended nutrition, barcode and recipe snapshots', () {
    final first = FoodLibraryCodec.decode(input);
    final second = FoodLibraryCodec.decode(FoodLibraryCodec.encode(first));
    expect(second.products.single.code, '4006381333931');
    expect(second.products.single.nutriments.vitaminB12100, 0.41);
    expect(second.products.single.nutriments.fiber100, 0);
    expect(second.products.single.nutriments.iron100, isNull);
    expect(second.recipes.single.ingredients.single.snapshotMeal.nutriments.vitaminC100, 12);
    expect(second.recipes.single.aggregatedNutrimentsPer100.energyKcal100, 40);
    expect(second.recipes.single.aggregatedNutrimentsPer100.vitaminC100, 6);
    expect(FoodLibraryCodec.encode(first), FoodLibraryCodec.encode(second));
  });
  test('rejects unknown unit and invalid values before saving', () {
    expect(() => FoodLibraryCodec.decode(input.replaceFirst('"unit":"g"', '"unit":"cup"')), throwsFormatException);
    expect(() => FoodLibraryCodec.decode(input.replaceFirst('52.5', '-52.5')), throwsFormatException);
    expect(() => FoodLibraryCodec.decode(input.replaceFirst('"schemaVersion":1', '"schemaVersion":2')), throwsFormatException);
  });
  test('QR and JSON use the same schema', () {
    final original = FoodLibraryCodec.decode(input);
    final qr = FoodLibraryCodec.qrPrefix + FoodLibraryCodec.encode(original, pretty: false);
    expect(FoodLibraryCodec.encode(FoodLibraryCodec.decode(qr)), FoodLibraryCodec.encode(original));
  });
  test('does not equate null and zero', () {
    final a = FoodLibraryCodec.decode(input).products.single;
    final b = FoodLibraryCodec.decode(input.replaceFirst('"fiber":0','"fiber":null')).products.single;
    expect(FoodLibraryCodec.productKey(a), isNot(FoodLibraryCodec.productKey(b)));
  });
}
