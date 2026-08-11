import 'package:flutter_test/flutter_test.dart';
import 'package:nutribovinos_desktop/features/nutrition/data/nutrition_catalog_loader.dart';
import 'package:nutribovinos_desktop/features/nutrition/domain/editable_food.dart';
import 'package:nutribovinos_desktop/features/nutrition/domain/nutrition_constants.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('loads every food key from the project JSON asset', () async {
    final foods = await const NutritionCatalogLoader().load();

    expect(foods.map((food) => food.key).toSet(), foodKeys.toSet());
  });

  test('keeps the updated spreadsheet formulation and mixer scenario',
      () async {
    final editableFoods = await const NutritionCatalogLoader().load();
    EditableFood food(String key) =>
        editableFoods.firstWhere((item) => item.key == key);

    expect(food('cornSilage').dietPct, isEmpty);
    expect(food('transitionPasture').dietPct, '40');
    expect(food('cornGrain').dietPct, '48');
    expect(food('whiteSalt').dietPct, '2');
    expect(food('confinattoC500').dietPct, '12');

    expect(food('summerPasture').mixer2DailyKg, '10,35');
    expect(food('transitionPasture').mixer2DailyKg, isEmpty);
    expect(food('cornGrain').mixer1DailyKg, '5,58');
    expect(food('confinattoC500').mixer1DailyKg, '1,25');
    expect(food('cornSilage').mixer1DailyKg, isEmpty);
    expect(food('cornSilage').mixer2DailyKg, isEmpty);
    expect(food('cornSilage').mixer3DailyKg, isEmpty);
  });
}
