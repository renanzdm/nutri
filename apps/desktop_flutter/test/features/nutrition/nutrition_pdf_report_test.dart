import 'package:flutter_test/flutter_test.dart';
import 'package:nutribovinos_desktop/features/nutrition/domain/editable_food.dart';
import 'package:nutribovinos_desktop/features/nutrition/domain/nutrition_calculator.dart';
import 'package:nutribovinos_desktop/features/nutrition/domain/nutrition_inputs.dart';
import 'package:nutribovinos_desktop/features/nutrition/services/nutrition_pdf_report.dart';

void main() {
  test('generates a PDF report from formulation and rentability', () async {
    const inputs = NutritionInputs(
      breed: NutritionBreed.cruzado,
      category: NutritionCategory.maleNotCastrated,
      productionSystem: NutritionProductionSystem.confinement,
      initialWeightKg: 400,
      finalWeightKg: 500,
      dailyGainKg: 1.5,
      carcassYieldPct: 54,
      boiMagroPrice: 250,
      boiGordoPrice: 300,
      operationalCostPerDay: 3.5,
      parameters: {
        'cornSilageDietDryMatter': 0.4,
        'cornSilageDryMatter': 0.35,
        'cornSilagePrice': 0.22,
        'cornSilageTdn': 0.65,
        'cornSilageProtein': 0.08,
        'cornGrainDietDryMatter': 0.6,
        'cornGrainDryMatter': 0.88,
        'cornGrainPrice': 1.1,
        'cornGrainTdn': 0.88,
        'cornGrainProtein': 0.09,
        'customFoodValues': {
          'cornSilage': {'source': 'ProduÃ§Ã£o prÃ³pria'},
          'cornGrain': {'source': 'Mercado'},
        },
      },
    );
    final snapshot = const NutritionCalculator().calculate(inputs).snapshot;

    final bytes = await const NutritionPdfReport().generate(
      inputs: inputs,
      snapshot: snapshot,
      foodNames: const {
        'cornSilage': 'Silagem de Milho',
        'cornGrain': 'Milho Grão',
      },
      foodCategories: const {
        'cornSilage': 'Volumoso',
        'cornGrain': 'Concentrado',
      },
      customColumns: const [
        FoodCustomColumn(key: 'source', name: 'Origem'),
      ],
      generatedAt: DateTime(2026, 8, 11, 10, 30),
    );

    expect(bytes.length, greaterThan(5000));
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });
}
