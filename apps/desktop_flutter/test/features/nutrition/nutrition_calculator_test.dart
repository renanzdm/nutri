import 'package:flutter_test/flutter_test.dart';
import 'package:nutribovinos_desktop/features/nutrition/data/nutrition_catalog_loader.dart';
import 'package:nutribovinos_desktop/features/nutrition/domain/editable_food.dart';
import 'package:nutribovinos_desktop/features/nutrition/domain/mixer_batch_calculator.dart';
import 'package:nutribovinos_desktop/features/nutrition/domain/nutrition_calculator.dart';
import 'package:nutribovinos_desktop/features/nutrition/domain/nutrition_inputs.dart';
import 'package:nutribovinos_desktop/features/nutrition/domain/nutrition_snapshot.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const calculator = NutritionCalculator();

  test('calculates mixer participation from batch dry matter', () {
    final result = const MixerBatchCalculator().calculate(
      foods: const [
        MixerBatchFoodInput(
          foodKey: 'wet',
          batchKg: 500,
          dryMatterPct: 50,
        ),
        MixerBatchFoodInput(
          foodKey: 'dry',
          batchKg: 500,
          dryMatterPct: 100,
        ),
      ],
      capacityKg: 1000,
    );

    expect(result.totalBatchKg, 1000);
    expect(result.totalDryMatterKg, 750);
    expect(result.participationByFood['wet'], closeTo(1 / 3, 1e-12));
    expect(result.participationByFood['dry'], closeTo(2 / 3, 1e-12));
    expect(result.pendingKg, 0);
    expect(result.excessKg, 0);
    expect(result.isComplete, isTrue);
  });

  test('reports incomplete, excessive and invalid mixer batches', () {
    final incomplete = const MixerBatchCalculator().calculate(
      foods: const [
        MixerBatchFoodInput(
          foodKey: 'missingDryMatter',
          batchKg: 300,
          dryMatterPct: 0,
        ),
        MixerBatchFoodInput(
          foodKey: 'corn',
          batchKg: 400,
          dryMatterPct: 90,
        ),
      ],
      capacityKg: 1000,
    );
    final excessive = const MixerBatchCalculator().calculate(
      foods: const [
        MixerBatchFoodInput(
          foodKey: 'corn',
          batchKg: 1100,
          dryMatterPct: 90,
        ),
      ],
      capacityKg: 1000,
    );

    expect(incomplete.pendingKg, 300);
    expect(incomplete.invalidDryMatterFoodKeys, ['missingDryMatter']);
    expect(incomplete.participationByFood.keys, ['corn']);
    expect(excessive.excessKg, 100);
    expect(excessive.isOverCapacity, isTrue);
  });

  test('exposes the selected mixer batch in the nutrition snapshot', () {
    final result = calculator.calculate(
      _referenceInput(
        overrides: {
          'mixerSelectedStage': 3,
          'mixer3CapacityKg': 1000,
          'mixerFoodKeys': ['cornGrain', 'cornSilage'],
          'cornGrainMixer3BatchKg': 400,
          'cornSilageMixer3BatchKg': 600,
        },
      ),
    );

    final batch = result.snapshot.mixer.selectedBatch;
    expect(result.snapshot.mixer.selectedStage, 3);
    expect(batch, isNotNull);
    expect(batch!.totalBatchKg, 1000);
    expect(batch.participationByFood.keys,
        containsAll(['cornGrain', 'cornSilage']));
  });

  test('calculates each mixer stage independently of the formulation stage',
      () {
    final first = calculator.calculate(
      _referenceInput(
        overrides: {
          'mixerFoodKeys': ['cornGrain', 'cornSilage'],
          'cornGrainMixer2DailyKg': 9,
          'cornSilageMixer2DailyKg': 1,
        },
      ),
    );
    final second = calculator.calculate(
      _referenceInput(
        overrides: {
          'mixerFoodKeys': ['cornGrain', 'cornSilage'],
          'cornGrainMixer2DailyKg': 1,
          'cornSilageMixer2DailyKg': 9,
        },
      ),
    );

    double stage2DailyKg(MixerSnapshot snapshot, String foodKey) {
      return snapshot.stage2.rows
          .firstWhere((row) => row.key == foodKey)
          .dailyKg;
    }

    expect(
      stage2DailyKg(first.snapshot.mixer, 'cornGrain'),
      closeTo(9, 1e-9),
    );
    expect(
      stage2DailyKg(second.snapshot.mixer, 'cornGrain'),
      closeTo(1, 1e-9),
    );
  });

  test('uses one percent dry matter when a food dry matter is zero', () {
    final result = calculator.calculate(
      _referenceInput(
        overrides: {
          'mixerSelectedStage': 2,
          'mixerFoodKeys': ['cornGrain'],
          'cornGrainDryMatter': 0,
          'cornGrainMixer2BatchKg': 500,
        },
      ),
    );

    final batch = result.snapshot.mixer.selectedBatch;
    expect(batch, isNotNull);
    expect(batch!.totalDryMatterKg, closeTo(5, 1e-9));
    expect(batch.invalidDryMatterFoodKeys, isEmpty);
  });

  test('calculates IMO from each mixer batch when no IMO is entered', () {
    final snapshot = calculator
        .calculate(
          _referenceInput(
            overrides: {
              'mixerSelectedStage': 3,
              'mixer3CapacityKg': 1000,
              'cornSilageMixer3BatchKg': 400,
              'cornGrainMixer3BatchKg': 600,
            },
          ),
        )
        .snapshot;

    final silage = snapshot.mixer.allocations.firstWhere(
      (allocation) => allocation.foodKey == 'cornSilage',
    );
    final grain = snapshot.mixer.allocations.firstWhere(
      (allocation) => allocation.foodKey == 'cornGrain',
    );
    expect(silage.stage3DailyKg, greaterThan(0));
    expect(grain.stage3DailyKg, greaterThan(0));
    expect(snapshot.mixer.stage3.totalDailyKg, greaterThan(0));
  });

  test('calculates the inverse IMO from the selected mixer batch', () {
    final snapshot = calculator
        .calculate(
          _referenceInput(
            overrides: {
              'mixerSelectedStage': 3,
              'mixer3CapacityKg': 1000,
              'cornSilageMixer3BatchKg': 400,
              'cornGrainMixer3BatchKg': 600,
            },
          ),
        )
        .snapshot;
    final totalImo = snapshot.formulation.originalMatterIntakeKg!;
    final silage = snapshot.mixer.allocations.firstWhere(
      (allocation) => allocation.foodKey == 'cornSilage',
    );
    final grain = snapshot.mixer.allocations.firstWhere(
      (allocation) => allocation.foodKey == 'cornGrain',
    );
    final batch = snapshot.mixer.selectedBatch!;

    expect(
      silage.stage3DailyKg,
      closeTo(
        totalImo * batch.batchParticipationByFood['cornSilage']!,
        1e-9,
      ),
    );
    expect(
      grain.stage3DailyKg,
      closeTo(
        totalImo * batch.batchParticipationByFood['cornGrain']!,
        1e-9,
      ),
    );
  });

  test('gets the same formulation values when the flow starts from the mixer',
      () {
    const capacityKg = 1000.0;
    final formulationFirst = calculator.calculate(
      _referenceInput(
        overrides: {
          'mixerSelectedStage': 3,
          'mixer3CapacityKg': capacityKg,
        },
      ),
    );
    final originalFormulation = formulationFirst.snapshot.formulation;
    final originalMatterByFood = {
      for (final row in originalFormulation.foodRows)
        row.foodKey: row.originalMatterIntakeKgPerDay!,
    };
    final originalMatterTotal = originalMatterByFood.values
        .fold<double>(0, (sum, value) => sum + value);
    final batchByFood = {
      for (final entry in originalMatterByFood.entries)
        entry.key: capacityKg * entry.value / originalMatterTotal,
    };
    final reversedBatch = const MixerBatchCalculator().calculate(
      foods: [
        for (final foodKey in ['cornSilage', 'cornGrain'])
          MixerBatchFoodInput(
            foodKey: foodKey,
            batchKg: batchByFood[foodKey]!,
            dryMatterPct: foodKey == 'cornSilage' ? 35 : 88,
          ),
      ],
      capacityKg: capacityKg,
    );
    final mixerFirstParameters = <String, Object?>{
      ..._referenceInput().parameters,
      'mixerSelectedStage': 3,
      'mixer3CapacityKg': capacityKg,
      'cornSilageMixer3BatchKg': batchByFood['cornSilage'],
      'cornGrainMixer3BatchKg': batchByFood['cornGrain'],
      'cornSilageDietDryMatter':
          reversedBatch.participationByFood['cornSilage'],
      'cornGrainDietDryMatter': reversedBatch.participationByFood['cornGrain'],
    };
    final mixerFirst = calculator
        .calculate(
          NutritionInputs(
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
            parameters: mixerFirstParameters,
          ),
        )
        .snapshot
        .formulation;

    void expectSame(double? actual, double? expected) {
      if (expected == null) {
        expect(actual, isNull);
      } else {
        expect(actual, closeTo(expected, 1e-10));
      }
    }

    expectSame(mixerFirst.totalDietDryMatterPct,
        originalFormulation.totalDietDryMatterPct);
    expectSame(
        mixerFirst.dietDifferencePct, originalFormulation.dietDifferencePct);
    expectSame(
        mixerFirst.dryMatterIntakeKg, originalFormulation.dryMatterIntakeKg);
    expectSame(mixerFirst.originalMatterIntakeKg,
        originalFormulation.originalMatterIntakeKg);
    expectSame(
        mixerFirst.costPerKgDryMatter, originalFormulation.costPerKgDryMatter);
    expectSame(mixerFirst.costPerDay, originalFormulation.costPerDay);
    for (final key in originalFormulation.values.keys) {
      expectSame(mixerFirst[key], originalFormulation[key]);
    }
    for (final originalRow in originalFormulation.foodRows) {
      final mixerRow = mixerFirst.foodRows
          .firstWhere((row) => row.foodKey == originalRow.foodKey);
      expectSame(mixerRow.dryMatterIntakeKgPerDay,
          originalRow.dryMatterIntakeKgPerDay);
      expectSame(mixerRow.originalMatterIntakeKgPerDay,
          originalRow.originalMatterIntakeKgPerDay);
      expectSame(mixerRow.costPerDay, originalRow.costPerDay);
    }
  });

  test('uses selected mixer batch to calculate its inverse IMO', () {
    final snapshot = calculator
        .calculate(
          _referenceInput(
            overrides: {
              'mixerSelectedStage': 2,
              'mixer2CapacityKg': 800,
              'cornSilageMixer2BatchKg': 200,
              'cornGrainMixer2BatchKg': 600,
              'cornSilageMixer1DailyKg': 2,
              'cornGrainMixer3DailyKg': 3,
            },
          ),
        )
        .snapshot;
    final mixer = snapshot.mixer;

    expect(mixer.stage1.totalDailyKg, 2);
    expect(mixer.stage2.totalDailyKg, greaterThan(0));
    expect(
      mixer.stage2.totalDailyKg,
      closeTo(4, 1e-9),
    );
    expect(
      mixer.stage2.rows.firstWhere((row) => row.key == 'mixer1').batchKg,
      closeTo(2 / mixer.stage2.totalDailyKg * 800, 1e-9),
    );
  });

  test('ignores invalid reverse batch values without producing NaN', () {
    final snapshot = calculator
        .calculate(
          _referenceInput(
            overrides: {
              'mixerSelectedStage': 3,
              'mixer3CapacityKg': 1000,
              'cornSilageMixer3BatchKg': -10,
              'cornGrainMixer3BatchKg': double.nan,
            },
          ),
        )
        .snapshot;

    expect(snapshot.mixer.selectedBatch, isNull);
    for (final allocation in snapshot.mixer.allocations) {
      expect(allocation.stage3DailyKg.isFinite, isTrue);
    }
  });

  test('calculates entrada and pbmic locally', () {
    final result = calculator.calculate(_referenceInput());

    expect(result.calculationEngine, 'native-dart-offline');
    expect(
      result.snapshot.entrada['cmsKg'],
      closeTo(10.1024961666, 0.0000001),
    );
    expect(
      result.snapshot.entrada['ndtKg'],
      closeTo(7.2737972399, 0.0000001),
    );
    expect(result.snapshot.pbmic.a100Kg, closeTo(1.2024946635, 0.0000001));
    expect(result.snapshot.pbmic.b100G, closeTo(808.3442140907, 0.0000001));
  });

  test('changes the complete crossed-animal scenario for dairy purpose', () {
    final cut = calculator.calculate(_referenceInput()).snapshot;
    final dairy = calculator
        .calculate(
          NutritionInputs(
            breed: NutritionBreed.cruzado,
            purpose: NutritionPurpose.leite,
            category: NutritionCategory.maleNotCastrated,
            productionSystem: NutritionProductionSystem.confinement,
            initialWeightKg: 400,
            finalWeightKg: 500,
            dailyGainKg: 1.5,
            carcassYieldPct: 54,
            boiMagroPrice: 250,
            boiGordoPrice: 300,
            operationalCostPerDay: 3.5,
            parameters: _referenceInput().parameters,
          ),
        )
        .snapshot;

    expect(dairy.entrada['cmsKg'], lessThan(cut.entrada['cmsKg'] as num));
    expect(dairy.entrada['pbG'], greaterThan(cut.entrada['pbG'] as num));
    expect(
      dairy.formulation.dryMatterIntakeKg,
      lessThan(cut.formulation.dryMatterIntakeKg as num),
    );
    expect(
      dairy.rentability['custoAlimentar'],
      lessThan(cut.rentability['custoAlimentar'] as num),
    );
  });

  test('calculates formulation from local food parameters', () {
    final formulation =
        calculator.calculate(_referenceInput()).snapshot.formulation;
    final cornSilageRow = formulation.foodRows.firstWhere(
      (row) => row.foodKey == 'cornSilage',
    );

    expect(formulation.totalDietDryMatterPct, closeTo(1, 0.0000001));
    expect(formulation.dietDifferencePct, closeTo(0, 0.0000001));
    expect(formulation.costPerDay, closeTo(10.1169283039, 0.0000001));
    expect(formulation['tdnPct'], closeTo(0.788, 0.0000001));
    expect(formulation['calciumPct'], closeTo(0.00146, 0.0000001));
    expect(
      cornSilageRow.dryMatterIntakeKgPerDay,
      closeTo(4.0409984666, 0.0000001),
    );
    expect(
      cornSilageRow.originalMatterIntakeKgPerDay,
      closeTo(11.5457099046, 0.0000001),
    );
    expect(cornSilageRow['tdnPct'], closeTo(0.26, 0.0000001));
    expect(cornSilageRow['calciumGKg'], closeTo(1.28, 0.0000001));
  });

  test('calculates PDR and effective fiber for each formulation food', () {
    final formulation = calculator
        .calculate(
          _referenceInput(
            overrides: {
              'cornSilageProtein': 0.2,
              'cornSilageRumenProtein': 0.5,
              'cornSilageFiber': 0.4,
              'cornSilageEffectiveFiber': 0.75,
            },
          ),
        )
        .snapshot
        .formulation;
    final row = formulation.foodRows.firstWhere(
      (food) => food.foodKey == 'cornSilage',
    );

    expect(row['rumenProteinPct'], closeTo(0.04, 1e-12));
    expect(row['effectiveFiberPct'], closeTo(0.12, 1e-12));
  });

  test('calculates NPP as a weighted dietary value and food contribution', () {
    final formulation = calculator
        .calculate(
          _referenceInput(
            overrides: {
              'cornSilageNnpEquivalentProtein': 100,
              'cornGrainNnpEquivalentProtein': 200,
            },
          ),
        )
        .snapshot
        .formulation;
    final cornSilageRow = formulation.foodRows.firstWhere(
      (row) => row.foodKey == 'cornSilage',
    );

    expect(formulation['nnpEquivalentProteinGKg'], closeTo(160, 1e-12));
    expect(
      cornSilageRow['nnpEquivalentProteinGKg'],
      closeTo(40, 1e-12),
    );
  });

  test('calculates rentability without any API dependency', () {
    final rentability =
        calculator.calculate(_referenceInput()).snapshot.rentability;

    expect(rentability['diasEngorda'], closeTo(66.6666666667, 0.0000001));
    expect(rentability['ganhoArroba'], closeTo(4.6666666667, 0.0000001));
    expect(rentability['custoNoPeriodo'], closeTo(907.7952202624, 0.0000001));
    expect(rentability['receitaLiquida'], closeTo(1158.8714464043, 0.0000001));
  });

  test('leaves diet-dependent rentability empty without foods', () {
    final rentability = calculator
        .calculate(
          _referenceInput(
            overrides: {
              'cornSilageDietDryMatter': 0,
              'cornGrainDietDryMatter': 0,
            },
          ),
        )
        .snapshot
        .rentability;

    expect(rentability['diasEngorda'], isNotNull);
    expect(rentability['ganhoArroba'], isNotNull);
    expect(rentability['custoOperacional'], isNotNull);
    expect(rentability['custoBoiMagro'], isNotNull);
    expect(rentability['receitaBoiGordo'], isNotNull);
    expect(rentability['custoAlimentar'], isNull);
    expect(rentability['custoAlimentarPeriodo'], isNull);
    expect(rentability['custoArrobaEngordada'], isNull);
    expect(rentability['custoNoPeriodo'], isNull);
    expect(rentability['custoTotal'], isNull);
    expect(rentability['receitaLiquida'], isNull);
    expect(rentability['rentabilidadePeriodoPct'], isNull);
    expect(rentability['rentabilidadeMesPct'], isNull);
  });

  test('accepts comma decimal parameter values', () {
    final input = _referenceInput(
      overrides: {
        'cornSilageDietDryMatter': '0,4',
        'cornGrainDietDryMatter': '0,6',
      },
    );

    final formulation = calculator.calculate(input).snapshot.formulation;

    expect(formulation.totalDietDryMatterPct, closeTo(1, 0.0000001));
  });

  test('includes a custom food in formulation calculations', () {
    final formulation = calculator
        .calculate(
          _referenceInput(
            overrides: {
              'foodKeys': ['custom_test'],
              'custom_testDietDryMatter': 1,
              'custom_testDryMatter': .5,
              'custom_testPrice': 2,
              'custom_testTdn': .7,
              'custom_testProtein': .2,
            },
          ),
        )
        .snapshot
        .formulation;

    expect(formulation.foodRows.single.foodKey, 'custom_test');
    expect(formulation.totalDietDryMatterPct, 1);
    expect(formulation['tdnPct'], closeTo(.7, 1e-12));
    expect(formulation['proteinPct'], closeTo(.2, 1e-12));
    expect(formulation.costPerDay, greaterThan(0));
  });

  test('calculates custom food columns as weighted diet levels', () {
    final formulation = calculator
        .calculate(
          _referenceInput(
            overrides: {
              'customFoodValues': {
                'cornSilage': {'custom_ndf': 10},
                'cornGrain': {'custom_ndf': '20,5'},
              },
            },
          ),
        )
        .snapshot
        .formulation;

    expect(
      formulation['customFoodColumn.custom_ndf'],
      closeTo(16.3, 1e-12),
    );
  });

  test('treats missing or invalid custom column values as zero', () {
    final formulation = calculator
        .calculate(
          _referenceInput(
            overrides: {
              'customFoodValues': {
                'cornSilage': {'custom_mineral': '10'},
                'cornGrain': {'custom_mineral': 'invalido'},
              },
            },
          ),
        )
        .snapshot
        .formulation;

    expect(
      formulation['customFoodColumn.custom_mineral'],
      closeTo(4, 1e-12),
    );
  });

  test('supports multiple custom columns independently', () {
    final formulation = calculator
        .calculate(
          _referenceInput(
            overrides: {
              'customFoodValues': {
                'cornSilage': {
                  'custom_a': 2,
                  'custom_b': 100,
                },
                'cornGrain': {
                  'custom_a': 8,
                  'custom_b': 50,
                },
              },
            },
          ),
        )
        .snapshot
        .formulation;

    expect(formulation['customFoodColumn.custom_a'], closeTo(5.6, 1e-12));
    expect(formulation['customFoodColumn.custom_b'], closeTo(70, 1e-12));
  });

  test('chains mixer 2 into the third stage without duplicating mixer 1', () {
    final mixer = calculator
        .calculate(
          _referenceInput(
            overrides: {
              'mixer1CapacityKg': 800,
              'mixer2CapacityKg': 1000,
              'mixer3CapacityKg': 1000,
              'cornGrainMixer1DailyKg': 5,
              'cornSilageMixer2DailyKg': 10,
              'soybeanMealMixer3DailyKg': 2,
            },
          ),
        )
        .snapshot
        .mixer;

    expect(mixer.stage1.totalDailyKg, 5);
    expect(mixer.stage1.batchTotalKg, closeTo(800, 0.0000001));
    expect(mixer.stage2.totalDailyKg, 15);
    expect(mixer.stage2.batchTotalKg, closeTo(1000, 0.0000001));
    expect(mixer.stage3.totalDailyKg, 17);
    expect(mixer.stage3.batchTotalKg, closeTo(1000, 0.0000001));
    expect(mixer.stage3.batchShareTotal, closeTo(1, 0.0000001));
    expect(mixer.directIngredientsTotalKg, 17);
    expect(
      mixer.allocations
          .firstWhere((row) => row.foodKey == 'cornGrain')
          .allocatedDailyKg,
      5,
    );
    expect(
      mixer.stage3.rows.where((row) => row.isPreviousMix).map((row) => row.key),
      ['mixer2'],
    );
  });

  test('calculates only the foods selected for the mixer', () {
    final mixer = calculator
        .calculate(
          _referenceInput(
            overrides: {
              'mixerFoodKeys': ['cornGrain'],
              'mixer1CapacityKg': 800,
              'cornGrainMixer1DailyKg': 5,
              'cornSilageMixer1DailyKg': 10,
            },
          ),
        )
        .snapshot
        .mixer;

    expect(mixer.allocations.map((row) => row.foodKey), ['cornGrain']);
    expect(mixer.stage1.totalDailyKg, 5);
    expect(mixer.stage1.rows.single.key, 'cornGrain');
  });

  test('matches the updated spreadsheet formulation reference', () async {
    final foods = await const NutritionCatalogLoader().load();
    final result = calculator.calculate(
      NutritionInputs(
        breed: NutritionBreed.zebuino,
        category: NutritionCategory.maleNotCastrated,
        productionSystem: NutritionProductionSystem.pasture,
        initialWeightKg: 400,
        finalWeightKg: 550,
        dailyGainKg: 1.3,
        consumptionAdjustmentPct: 0.05,
        carcassYieldPct: 54,
        boiMagroPrice: 250,
        boiGordoPrice: 300,
        operationalCostPerDay: 3.5,
        parameters: _parametersFromFoods(foods),
      ),
    );
    final formulation = result.snapshot.formulation;

    expect(result.snapshot.entrada['cmsKg'], closeTo(10.3485290758, 1e-9));
    expect(formulation.totalDietDryMatterPct, closeTo(1.02, 1e-12));
    expect(formulation.dietDifferencePct, closeTo(-0.02, 1e-12));
    expect(formulation.dryMatterIntakeKg, closeTo(10.5554996573, 1e-9));
    expect(formulation.originalMatterIntakeKg, closeTo(17.3974971345, 1e-9));
    expect(formulation.costPerDay, closeTo(11.0974853938, 1e-9));
    expect(formulation.costPerKgDryMatter, closeTo(1.0513462891, 1e-9));
    expect(formulation.dietDryMatterPct, closeTo(0.6067251844, 1e-9));
    expect(formulation['tdnPct'], closeTo(0.6304, 1e-12));
    expect(formulation['targetTdnPct'], closeTo(0.6278084271, 1e-9));
    expect(formulation['proteinPct'], closeTo(0.14, 1e-12));
    expect(formulation['rumenProteinPct'], closeTo(0.11123536, 1e-12));
    expect(
      formulation['rumenProteinToTdnRatio'],
      closeTo(0.1764520304568528, 1e-12),
    );
    expect(formulation['targetRumenProteinPct'], closeTo(0.075648, 1e-12));
    expect(
      formulation['adaptationRumenProteinPct'],
      closeTo(0.075648, 1e-12),
    );
    expect(
      formulation['targetProteinPct'],
      closeTo(0.1156853325, 1e-9),
    );
    expect(
      formulation['adaptationProteinPct'],
      closeTo(0.1249401591, 1e-9),
    );
    expect(formulation['fiberPct'], closeTo(0.36552, 1e-12));
    expect(formulation['effectiveFiberPct'], closeTo(0.2836224, 1e-12));
    expect(formulation['etherExtractPct'], closeTo(0.02876, 1e-12));
    expect(formulation['calciumPct'], closeTo(0.007536, 1e-12));
    expect(formulation['phosphorusPct'], closeTo(0.00302, 1e-12));
    expect(formulation['sodiumPct'], closeTo(0.0096, 1e-12));
    expect(formulation['monensinPpm'], closeTo(24, 1e-12));
    expect(formulation['starchPct'], closeTo(0.336, 1e-12));
    expect(formulation['vitaminAUiKg'], closeTo(2400, 1e-12));
  });

  test('matches the updated spreadsheet rentability reference', () async {
    final foods = await const NutritionCatalogLoader().load();
    final rentability = calculator
        .calculate(
          NutritionInputs(
            breed: NutritionBreed.zebuino,
            category: NutritionCategory.maleNotCastrated,
            productionSystem: NutritionProductionSystem.pasture,
            initialWeightKg: 400,
            finalWeightKg: 550,
            dailyGainKg: 1.3,
            consumptionAdjustmentPct: 0.05,
            carcassYieldPct: 53,
            boiMagroPrice: 360,
            boiGordoPrice: 340,
            operationalCostPerDay: 2.5,
            parameters: _parametersFromFoods(foods),
          ),
        )
        .snapshot
        .rentability;

    expect(rentability['pesoEntradaMA'], closeTo(13.3333333333, 1e-9));
    expect(rentability['pesoSaidaMA'], closeTo(19.4333333333, 1e-9));
    expect(rentability['diasEngorda'], closeTo(115.3846153846, 1e-9));
    expect(rentability['ganhoArroba'], closeTo(6.1, 1e-12));
    expect(rentability['custoAlimentar'], closeTo(11.0974853938, 1e-9));
    expect(rentability['custoOperacional'], closeTo(2.5, 1e-12));
    expect(rentability['custoArrobaEngordada'], closeTo(257.2033807146, 1e-9));
    expect(rentability['custoBoiMagro'], closeTo(4800, 1e-9));
    expect(rentability['custoNoPeriodo'], closeTo(1568.9406223593, 1e-9));
    expect(rentability['receitaBoiGordo'], closeTo(6607.3333333333, 1e-9));
    expect(rentability['receitaLiquida'], closeTo(238.3927109741, 1e-9));
    expect(rentability['rentabilidadePeriodoPct'], closeTo(0.0374305124, 1e-9));
    expect(rentability['rentabilidadeMesPct'], closeTo(0.0097319332, 1e-9));
  });
}

Map<String, Object?> _parametersFromFoods(List<EditableFood> foods) {
  final parameters = <String, Object?>{};

  for (final food in foods) {
    parameters['${food.key}Price'] = food.price;
    parameters['${food.key}DryMatter'] = _percent(food.dryMatterPct);
    parameters['${food.key}DietDryMatter'] = _percent(food.dietPct);
    parameters['${food.key}Tdn'] = _percent(food.tdnPct);
    parameters['${food.key}Protein'] = _percent(food.proteinPct);
    parameters['${food.key}NnpEquivalentProtein'] =
        food.nnpEquivalentProteinGKg;
    parameters['${food.key}RumenProtein'] = _percent(food.rumenProteinPct);
    parameters['${food.key}Fiber'] = _percent(food.fiberPct);
    parameters['${food.key}EffectiveFiber'] = _percent(food.effectiveFiberPct);
    parameters['${food.key}EtherExtract'] = _percent(food.etherExtractPct);
    parameters['${food.key}Starch'] = _percent(food.starchPct);
    parameters['${food.key}Calcium'] = food.calciumGKg;
    parameters['${food.key}Phosphorus'] = food.phosphorusGKg;
    parameters['${food.key}Potassium'] = food.potassiumGKg;
    parameters['${food.key}Sulfur'] = food.sulfurGKg;
    parameters['${food.key}Sodium'] = food.sodiumGKg;
    parameters['${food.key}Magnesium'] = food.magnesiumGKg;
    parameters['${food.key}Cobalt'] = food.cobaltMgKg;
    parameters['${food.key}Copper'] = food.copperMgKg;
    parameters['${food.key}Iodine'] = food.iodineMgKg;
    parameters['${food.key}Manganese'] = food.manganeseMgKg;
    parameters['${food.key}Selenium'] = food.seleniumMgKg;
    parameters['${food.key}Zinc'] = food.zincMgKg;
    parameters['${food.key}Chromium'] = food.chromiumMgKg;
    parameters['${food.key}Monensin'] = food.monensinMgKg;
    parameters['${food.key}Virginiamycin'] = food.virginiamycinMgKg;
    parameters['${food.key}Salinomycin'] = food.salinomycinMgKg;
    parameters['${food.key}VitaminA'] = food.vitaminAUiKg;
  }

  return parameters;
}

double _percent(String value) {
  if (value.trim().isEmpty) {
    return 0;
  }
  return double.parse(value.replaceAll(',', '.')) / 100;
}

NutritionInputs _referenceInput({Map<String, Object?> overrides = const {}}) {
  final parameters = <String, Object?>{
    'cornSilageDietDryMatter': 0.4,
    'cornSilageDryMatter': 0.35,
    'cornSilagePrice': 0.22,
    'cornSilageTdn': 0.65,
    'cornSilageProtein': 0.08,
    'cornSilageCalcium': 3.2,
    'cornGrainDietDryMatter': 0.6,
    'cornGrainDryMatter': 0.88,
    'cornGrainPrice': 1.1,
    'cornGrainTdn': 0.88,
    'cornGrainProtein': 0.09,
    'cornGrainCalcium': 0.3,
    ...overrides,
  };

  return NutritionInputs(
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
    parameters: parameters,
  );
}
