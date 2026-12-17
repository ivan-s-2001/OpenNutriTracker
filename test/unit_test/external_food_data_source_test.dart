import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:opennutritracker/features/add_meal/data/data_sources/external_food_data_source.dart';

class _Credentials extends ExternalFoodCredentials {
  final Map<ExternalFoodSource, String> values;
  _Credentials(this.values);
  @override
  Future<String?> read(ExternalFoodSource source) async => values[source];
}

const barcode = '4006381333931';
const otherBarcode = '012345678905';

Map<String, dynamic> usda(String code, {int id = 1001}) => {
  'fdcId': id,
  'description': 'Test milk',
  'brandOwner': 'Test',
  'gtinUpc': code,
  'servingSize': 25,
  'servingSizeUnit': 'g',
  'foodNutrients': [
    {'nutrientId': 1008, 'value': 120},
    {'nutrientId': 1003, 'value': 6},
    {'nutrientId': 1004, 'value': 4},
    {'nutrientId': 1005, 'value': 15},
    {'nutrientId': 1093, 'value': 38},
  ],
};

Map<String, dynamic> yazio(String code) => {
  'name': 'Test yogurt',
  'producer': 'Test',
  'base_unit': 'g',
  'eans': [code],
  'nutrients': {
    'energy.energy': 1.2,
    'nutrient.carb': 0.15,
    'nutrient.fat': 0.04,
    'nutrient.protein': 0.06,
  },
};

http.Response jsonResponse(Object body) => http.Response(jsonEncode(body), 200);

void main() {
  test('GTIN comparison preserves packaging indicator and leading zeroes', () {
    expect(canonicalGtin(otherBarcode), canonicalGtin('0012345678905'));
    expect(canonicalGtin(barcode), '04006381333931');
    expect(canonicalGtin('4006381333932'), isNull);
    expect(externalMealGtin('ext:usda:04006381333931:123'), canonicalGtin(barcode));
    expect(externalMealGtin('4006381333931'), isNull);
  });

  test('USDA per-100 nutrient IDs and source are preserved', () {
    final meal = ExternalFoodDataSource.parseUsda(usda(barcode))!;
    expect(meal.backendSource, 'external_usda');
    expect(meal.nutriments.energyKcal100, 120);
    expect(meal.nutriments.proteins100, 6);
    expect(meal.nutriments.sodium100, 38);
    expect(meal.servingQuantity, 25);
    expect(meal.detailed, isTrue);
  });

  test('YAZIO per-unit values are normalized exactly once', () {
    final meal = ExternalFoodDataSource.parseYazio(yazio(barcode), 'id', barcode)!;
    expect(meal.nutriments.energyKcal100, closeTo(120, 0.001));
    expect(meal.nutriments.proteins100, closeTo(6, 0.001));
    expect(meal.nutriments.carbohydrates100, closeTo(15, 0.001));
    expect(meal.nutriments.fat100, closeTo(4, 0.001));
    expect(meal.nutriments.sugars100, isNull);
    expect(meal.backendSource, 'external_yazio');
    expect(ExternalFoodDataSource.parseYazio(yazio(otherBarcode), 'id', barcode), isNull);
    expect(ExternalFoodDataSource.parseYazio({
      ...yazio(barcode), 'base_unit': 'piece',
    }, 'id', barcode), isNull);
  });

  test('USDA barcode search excludes similar but different products', () async {
    final client = MockClient((request) async {
      expect(request.url.host, 'api.nal.usda.gov');
      expect(request.method, 'POST');
      final body = jsonDecode(request.body) as Map;
      expect(body['query'], barcode);
      expect(body['dataType'], ['Branded']);
      return jsonResponse({'foods': [
        usda(otherBarcode, id: 1002), usda(barcode),
      ]});
    });
    final result = await ExternalFoodDataSource(client, _Credentials({
      ExternalFoodSource.usda: 'fixture-key',
    })).search(barcode, barcode: true);
    expect(result.failed, isFalse);
    expect(result.meals, hasLength(1));
    expect(externalMealGtin(result.meals.single.code), canonicalGtin(barcode));
  });

  test('YAZIO reads detail and verifies actual barcode rather than summary', () async {
    final paths = <String>[];
    final client = MockClient((request) async {
      expect(request.url.host, 'yzapi.yazio.com');
      expect(request.headers['authorization'], 'Bearer fixture-token');
      paths.add(request.url.path);
      if (request.url.path == '/v22/user') {
        return jsonResponse({'sex': 'male', 'country': 'RU', 'language': 'ru'});
      }
      if (request.url.path == '/v22/products/search') {
        expect(request.url.queryParameters['query'], barcode);
        return jsonResponse([{'product_id': 'wrong'}, {'product_id': 'right'}]);
      }
      return jsonResponse(yazio(request.url.path.endsWith('/right') ? barcode : otherBarcode));
    });
    final result = await ExternalFoodDataSource(client, _Credentials({
      ExternalFoodSource.yazio: 'fixture-token',
    })).search(barcode, barcode: true);
    expect(result.failed, isFalse);
    expect(result.meals, hasLength(1));
    expect(paths, contains('/v22/products/right'));
    expect(result.meals.single.code, endsWith(':right'));
  });

  test('one provider failure does not hide another provider result', () async {
    final client = MockClient((request) async {
      if (request.url.host == 'yzapi.yazio.com') {
        return http.Response('', 403);
      }
      return jsonResponse({'foods': [usda(barcode)]});
    });
    final source = ExternalFoodDataSource(client, _Credentials({
      ExternalFoodSource.usda: 'fixture-key',
      ExternalFoodSource.yazio: 'fixture-token',
    }));
    final result = await source.search(barcode, barcode: true);
    expect(result.failed, isTrue);
    expect(result.meals.single.backendSource, 'external_usda');
  });

  test('no credentials or invalid barcode means no external requests', () async {
    final client = MockClient((_) async => throw StateError('unexpected network request'));
    final source = ExternalFoodDataSource(client, _Credentials({}));
    expect(await source.hasConfiguredSources(), isFalse);
    expect((await source.search(barcode, barcode: true)).meals, isEmpty);
    expect((await source.search('123', barcode: true)).failed, isFalse);
  });
}
