import 'package:flutter_test/flutter_test.dart';
import 'package:opennutritracker/core/domain/entity/intake_entity.dart';
import 'package:opennutritracker/core/domain/entity/intake_type_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_entity.dart';
import 'package:opennutritracker/features/add_meal/domain/entity/meal_nutriments_entity.dart';
import 'package:opennutritracker/features/home/presentation/widgets/intake_vertical_list.dart';

IntakeEntity _intake(IntakeTypeEntity type, String name) {
  return IntakeEntity(
    id: 'intake-$name',
    unit: 'g',
    amount: 100,
    type: type,
    dateTime: DateTime(2026, 6, 15, 8),
    meal: MealEntity(
      code: 'meal-$name',
      name: name,
      url: null,
      mealQuantity: '100',
      mealUnit: 'g',
      servingQuantity: null,
      servingUnit: 'g',
      servingSize: '100 g',
      nutriments: MealNutrimentsEntity(
        energyKcal100: 200,
        carbohydrates100: 20,
        fat100: 10,
        proteins100: 5,
        sugars100: null,
        saturatedFat100: null,
        fiber100: null,
      ),
      source: MealSourceEntity.custom,
    ),
  );
}

void main() {
  test('a zero-share meal is shown only while it contains an entry', () {
    final porridge = _intake(IntakeTypeEntity.breakfast, 'Porridge');
    expect(IntakeVerticalList.isShown(sharePct: 0, intakes: [porridge]), isTrue);
    expect(IntakeVerticalList.isShown(sharePct: 0, intakes: []), isFalse);
    expect(IntakeVerticalList.isShown(sharePct: 100, intakes: []), isTrue);
  });
}
