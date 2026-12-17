import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:opennutritracker/core/utils/secure_app_storage_provider.dart';
import 'package:opennutritracker/features/add_meal/data/dto/fdc/fdc_const.dart';
import 'package:opennutritracker/features/add_meal/data/dto/fdc/fdc_food_nutriment_dto.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_nutriments_entity.dart';
import 'package:opennutritracker/features/scanner/util/barcode_check_digit.dart';

enum ExternalFoodSource {
  usda('external_usda'),
  yazio('external_yazio');

  final String code;
  const ExternalFoodSource(this.code);
}

/// User-supplied credentials, never embedded in the binary or exported
/// with food records. An empty value disables the corresponding provider.
class ExternalFoodCredentials {
  Future<String?> read(ExternalFoodSource source) =>
      SecureAppStorageProvider.secureAppStorage.read(key: source.code);

  Future<void> write(ExternalFoodSource source, String value) =>
      value.trim().isEmpty
      ? SecureAppStorageProvider.secureAppStorage.delete(key: source.code)
      : SecureAppStorageProvider.secureAppStorage.write(
          key: source.code, value: value.trim());
}

/// GTIN formats are equivalent only when their zero-padded GTIN-14s agree.
String? canonicalGtin(String? value) {
  final code = value?.trim() ?? '';
  return isValidBarcodeCheckDigit(code) ? code.padLeft(14, '0') : null;
}

String? externalMealGtin(String? code) {
  if (code == null) return null;
  final parts = code.split(':');
  if (parts.length < 4 || parts.first != 'ext') return null;
  return canonicalGtin(parts[2]);
}

class ExternalFoodSearchResult {
  final List<MealEntity> meals;
  final bool failed;
  const ExternalFoodSearchResult(this.meals, {this.failed = false});
}

/// No credentials or response bodies in errors (URLs may contain keys).
class ExternalFoodRequestException implements Exception {
  final int? status;
  const ExternalFoodRequestException([this.status]);
}

class ExternalFoodDataSource {
  final http.Client _client;
  final ExternalFoodCredentials _credentials;
  static const timeout = Duration(seconds: 8);

  ExternalFoodDataSource(this._client, this._credentials);

  Future<bool> hasConfiguredSources() async {
    for (final source in ExternalFoodSource.values) {
      try {
        if ((await _credentials.read(source))?.trim().isNotEmpty == true) return true;
      } catch (_) {
        // Missing secure storage must never break the built-in OFF lookup.
      }
    }
    return false;
  }

  /// Each enabled provider is isolated. An outage is not a negative result.
  Future<ExternalFoodSearchResult> search(
    String query, {
    bool barcode = false,
    bool Function(String source)? enabled,
  }) async {
    final text = query.trim();
    if (text.length < 2 || (barcode && canonicalGtin(text) == null)) {
      return const ExternalFoodSearchResult([]);
    }
    final results = await Future.wait([
      for (final source in ExternalFoodSource.values)
        if (enabled?.call(source.code) ?? true)
          _searchOne(source, text, barcode),
    ]);
    return ExternalFoodSearchResult(
      [for (final result in results) ...result.meals],
      failed: results.any((result) => result.failed),
    );
  }

  Future<ExternalFoodSearchResult> _searchOne(
    ExternalFoodSource source, String query, bool barcode,
  ) async {
    try {
      final credential = (await _credentials.read(source))?.trim();
      if (credential == null || credential.isEmpty) {
        return const ExternalFoodSearchResult([]);
      }
      final meals = await (switch (source) {
        ExternalFoodSource.usda => _searchUsda(query, credential, barcode),
        ExternalFoodSource.yazio => _searchYazio(query, credential, barcode),
      }).timeout(timeout);
      return ExternalFoodSearchResult(meals);
    } catch (_) {
      return const ExternalFoodSearchResult([], failed: true);
    }
  }

  Future<dynamic> _json(Future<http.Response> Function() call) async {
    try {
      final response = await call().timeout(timeout);
      if (response.statusCode != 200) {
        throw ExternalFoodRequestException(response.statusCode);
      }
      return jsonDecode(response.body);
    } catch (error) {
      if (error is ExternalFoodRequestException) rethrow;
      throw const ExternalFoodRequestException();
    }
  }

  Future<List<MealEntity>> _searchUsda(
    String query, String key, bool barcode,
  ) async {
    final uri = Uri.https('api.nal.usda.gov', '/fdc/v1/foods/search',
        {'api_key': key});
    final response = await _json(() => _client.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'query': query,
        'dataType': ['Branded'],
        'pageSize': 25,
      }),
    ));
    final rows = _object(response)['foods'];
    if (rows is! List) throw const ExternalFoodRequestException();
    final meals = <MealEntity>[];
    for (final raw in rows) {
      if (raw is! Map) continue;
      final row = _object(raw);
      final gtin = canonicalGtin(row['gtinUpc']?.toString());
      if (barcode && gtin != canonicalGtin(query)) continue;
      final meal = parseUsda(row);
      if (meal != null) meals.add(meal);
    }
    return meals;
  }

  /// Community-documented private endpoint. Requires an access token the
  /// account holder is authorized to use. Do not impersonate an official
  /// app version, extract client secrets or bypass subscription gates.
  /// A 401/403 is treated as an unavailable provider.
  Future<List<MealEntity>> _searchYazio(
    String query, String token, bool barcode,
  ) async {
    final headers = {
      'Authorization': 'Bearer $token',
      'Accept': 'application/json',
    };
    final profile = _object(await _json(() => _client.get(
      Uri.https('yzapi.yazio.com', '/v22/user'), headers: headers)));
    final sex = _text(profile['sex']);
    final country = _text(profile['food_database_country']) ??
        _text(profile['country']);
    final language = _text(profile['language']);
    if (sex == null || country == null) {
      throw const ExternalFoodRequestException();
    }
    final searchHeaders = {
      ...headers,
      if (language != null) 'Accept-Language': language,
    };
    final found = await _json(() => _client.get(
      Uri.https('yzapi.yazio.com', '/v22/products/search', {
        'query': query, 'sex': sex, 'countries': country,
        if (language != null) 'locales': language,
      }), headers: searchHeaders));
    if (found is! List) throw const ExternalFoodRequestException();

    // Summaries do not prove a barcode match or establish a nutritional
    // basis. Fetch a bounded set of full records instead.
    final ids = <String>{};
    for (final row in found) {
      if (row is! Map) continue;
      final id = _text(row['product_id']);
      if (id != null && RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(id)) {
        ids.add(id);
      }
      if (ids.length >= 5) break;
    }
    final details = await Future.wait([
      for (final id in ids)
        () async {
          try {
            final row = _object(await _json(() => _client.get(
              Uri.https('yzapi.yazio.com', '/v22/products/$id'),
              headers: searchHeaders)));
            return (meal: parseYazio(row, id, barcode ? query : null), failed: false);
          } catch (_) {
            return (meal: null as MealEntity?, failed: true);
          }
        }(),
    ]);
    final meals = details.map((result) => result.meal).whereType<MealEntity>().toList();
    if (meals.isEmpty && details.any((result) => result.failed)) {
      throw const ExternalFoodRequestException();
    }
    return meals;
  }

  static Map<String, dynamic> _object(dynamic value) {
    if (value is! Map) throw const ExternalFoodRequestException();
    return Map<String, dynamic>.from(value);
  }

  static String? _text(dynamic value) {
    if (value is! String || value.trim().isEmpty) return null;
    return value.trim();
  }

  static double? _number(dynamic value) {
    final n = value is num ? value.toDouble() :
        value is String ? double.tryParse(value) : null;
    return n != null && n.isFinite && n >= 0 ? n : null;
  }

  static bool usable(MealEntity meal) {
    final n = meal.nutriments;
    final core = [n.energyKcal100, n.proteins100, n.fat100, n.carbohydrates100];
    return meal.name?.trim().isNotEmpty == true &&
        core.every((v) => v != null && v.isFinite && v >= 0) &&
        n.energyKcal100! <= 1000 &&
        validateNutriments(n).isConsistent;
  }

  /// The search API returns nutrientId/value rather than nutrient_id/amount.
  static MealEntity? parseUsda(Map<String, dynamic> row) {
    final id = row['fdcId'];
    final name = _text(row['description']);
    final rawNutrients = row['foodNutrients'];
    if (id is! int || id <= 0 || name == null || rawNutrients is! List) {
      return null;
    }
    final nutrients = <FDCFoodNutrimentDTO>[];
    for (final item in rawNutrients) {
      if (item is! Map || item['nutrientId'] is! int) continue;
      final value = _number(item['value']);
      if (value == null) continue;
      nutrients.add(FDCFoodNutrimentDTO(
        nutrientId: item['nutrientId'] as int, amount: value));
    }
    final gtin = canonicalGtin(row['gtinUpc']?.toString());
    final serving = row['servingSizeUnit']?.toString().toLowerCase() == 'g'
        ? _number(row['servingSize']) : null;
    final meal = MealEntity(
      code: ['ext', 'usda', gtin ?? 'none', id.toString()].join(':'),
      name: name,
      brands: _text(row['brandName']) ?? _text(row['brandOwner']),
      url: FDCConst.getFoodDetailUrlString(id.toString()),
      mealQuantity: null,
      mealUnit: 'g',
      servingQuantity: serving != null && serving > 0 ? serving : null,
      servingUnit: serving != null && serving > 0 ? 'g' : null,
      servingSize: null,
      nutriments: MealNutrimentsEntity.fromFDCNutriments(nutrients),
      source: MealSourceEntity.fdc,
      backendSource: ExternalFoodSource.usda.code,
      detailed: true,
    );
    return usable(meal) ? meal : null;
  }

  /// Full YAZIO product nutrients are per one base unit, not per 100.
  static MealEntity? parseYazio(
    Map<String, dynamic> row, String id, String? requestedBarcode,
  ) {
    final name = _text(row['name']);
    if (name == null || row['is_deleted'] == true) return null;
    final base = _text(row['base_unit'])?.toLowerCase();
    final unit = switch (base) {
      'g' || 'gram' => 'g',
      'ml' || 'milliliter' => 'ml',
      _ => null,
    };
    if (unit == null || row['nutrients'] is! Map) return null;
    final eans = row['eans'];
    final gtins = eans is List
        ? eans.map((e) => canonicalGtin(e.toString())).whereType<String>().toList()
        : <String>[];
    final requested = canonicalGtin(requestedBarcode);
    if (requestedBarcode != null && (requested == null || !gtins.contains(requested))) {
      return null;
    }
    final gtin = requested ?? gtins.firstOrNull;
    final n = _object(row['nutrients']);
    double? per100(String key) {
      final value = _number(n[key]);
      return value == null ? null : value * 100;
    }
    final meal = MealEntity(
      code: ['ext', 'yazio', gtin ?? 'none', id].join(':'),
      name: name,
      brands: _text(row['producer']),
      url: 'https://www.yazio.com/',
      mealQuantity: null, mealUnit: unit,
      servingQuantity: null, servingUnit: null, servingSize: null,
      nutriments: MealNutrimentsEntity(
        energyKcal100: per100('energy.energy'),
        carbohydrates100: per100('nutrient.carb'),
        fat100: per100('nutrient.fat'),
        proteins100: per100('nutrient.protein'),
        sugars100: null, saturatedFat100: null, fiber100: null,
      ),
      source: MealSourceEntity.fdc,
      backendSource: ExternalFoodSource.yazio.code,
      detailed: true,
    );
    return usable(meal) ? meal : null;
  }
}
