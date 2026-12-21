import 'dart:math' as math;

import '../../../core/formatters/br_decimal_formatter.dart';
import 'mixer_batch_calculator.dart';
import 'nutrition_constants.dart';
import 'nutrition_inputs.dart';
import 'nutrition_snapshot.dart';

class NutritionCalculator {
  const NutritionCalculator();

  static const _decimalFormatter = BrDecimalFormatter();

  NutritionCalculationResult calculate(NutritionInputs input) {
    final entrada = _calculateEntrada(input);
    final pbmic = _calculatePbmic(entrada);
    final selectedBatch = _calculateSelectedBatch(input);
    final formulation = _calculateFormulation(input, entrada, pbmic);
    final mixer = _calculateMixer(
      input,
      formulation,
      selectedBatch: selectedBatch,
    );
    final rentability = _calculateRentability(input, formulation);

    return NutritionCalculationResult(
      calculationEngine: 'native-dart-offline',
      inputs: input,
      snapshot: NutritionSnapshot(
        entrada: entrada,
        pbmic: pbmic,
        formulation: formulation,
        mixer: mixer,
        rentability: rentability,
      ),
    );
  }

  MixerSnapshot _calculateMixer(
      NutritionInputs input, FormulationSnapshot formulation,
      {MixerBatchResult? selectedBatch}) {
    final parameters = input.parameters;
    final selectedStage = _selectedMixerStage(parameters);
    double dailyForStage(String key, int stage) {
      if (selectedBatch != null && stage == selectedStage) {
        final participation = selectedBatch.batchParticipationByFood[key];
        final total = selectedBatch.referenceDailyTotalKg > 0
            ? selectedBatch.referenceDailyTotalKg
            : formulation.originalMatterIntakeKg;
        if (participation != null && total != null && total > 0) {
          return total * participation;
        }
      }

      final entered =
          _parameterNumber(parameters, '${key}Mixer${stage}DailyKg');
      if (entered > 0) {
        return entered;
      }

      // The spreadsheet keeps the IMO allocation of each mixer independent.
      // The formulation IMO is shown as a reference column; it is not copied
      // automatically into any mixer allocation column.
      return 0;
    }

    final allocations = _mixerFoodKeys(parameters)
        .map(
          (key) => MixerFoodAllocation(
            foodKey: key,
            stage1DailyKg: dailyForStage(key, 1),
            stage2DailyKg: dailyForStage(key, 2),
            stage3DailyKg: dailyForStage(key, 3),
          ),
        )
        .toList(growable: false);

    List<_MixerSource> directSources(int stage) {
      return allocations
          .map((allocation) {
            final dailyKg = switch (stage) {
              1 => allocation.stage1DailyKg,
              2 => allocation.stage2DailyKg,
              _ => allocation.stage3DailyKg,
            };

            return _MixerSource(
              key: allocation.foodKey,
              label: allocation.foodKey,
              dailyKg: dailyKg,
            );
          })
          .where((source) => source.dailyKg > 0)
          .toList(growable: false);
    }

    final stage1 = _buildMixerStage(
      name: 'Misturador 1 (concentrado)',
      capacityKg: _parameterNumber(parameters, 'mixer1CapacityKg'),
      sources: directSources(1),
      batchByKey: selectedStage == 1 ? selectedBatch?.batchByFood : null,
    );
    final stage2 = _buildMixerStage(
      name: 'Misturador 2 (volumoso)',
      capacityKg: _parameterNumber(parameters, 'mixer2CapacityKg'),
      sources: [
        ...directSources(2),
        if (stage1.totalDailyKg > 0)
          _MixerSource(
            key: 'mixer1',
            label: 'Misturador 1',
            dailyKg: stage1.totalDailyKg,
            isPreviousMix: true,
          ),
      ],
      batchByKey: selectedStage == 2 ? selectedBatch?.batchByFood : null,
    );
    final stage3 = _buildMixerStage(
      name: 'Misturador 3',
      capacityKg: _parameterNumber(parameters, 'mixer3CapacityKg'),
      sources: [
        ...directSources(3),
        if (stage2.totalDailyKg > 0)
          _MixerSource(
            key: 'mixer2',
            label: 'Misturador 2',
            dailyKg: stage2.totalDailyKg,
            isPreviousMix: true,
          ),
      ],
      batchByKey: selectedStage == 3 ? selectedBatch?.batchByFood : null,
    );
    return MixerSnapshot(
      referenceOriginalMatterKg: formulation.originalMatterIntakeKg,
      allocations: allocations,
      stage1: stage1,
      stage2: stage2,
      stage3: stage3,
      selectedStage: selectedStage,
      selectedBatch: selectedBatch,
    );
  }

  int? _selectedMixerStage(Map<String, Object?> parameters) {
    final value = parameters['mixerSelectedStage'];
    if (value is num && value >= 1 && value <= 3) return value.toInt();
    final parsed = int.tryParse(value?.toString() ?? '');
    return parsed == null ? null : parsed.clamp(1, 3).toInt();
  }

  MixerBatchResult? _calculateSelectedBatch(NutritionInputs input) {
    final parameters = input.parameters;
    final stage = _selectedMixerStage(parameters);
    if (stage == null) return null;
    final capacity = _parameterNumber(parameters, 'mixer${stage}CapacityKg');
    final baselineBatches = parameters['mixerBaselineBatchKg'];
    final baselineDailyTotals = parameters['mixerBaselineDailyTotalKg'];
    final baselineDailyTotal = baselineDailyTotals is Map
        ? (baselineDailyTotals[stage] ?? baselineDailyTotals[stage.toString()])
                is num
            ? ((baselineDailyTotals[stage] ??
                        baselineDailyTotals[stage.toString()]) as num)
                    .toDouble()
            : 0.0
        : 0.0;
    double dailyTotalForStage(int stageNumber) {
      final directTotal = _mixerFoodKeys(parameters).fold<double>(
        0,
        (sum, key) => sum +
            _parameterNumber(parameters, '${key}Mixer${stageNumber}DailyKg'),
      );
      if (stageNumber == 1) return directTotal;
      return directTotal + dailyTotalForStage(stageNumber - 1);
    }
    final referenceDailyTotalKg = baselineDailyTotal > 0
        ? baselineDailyTotal
        : dailyTotalForStage(stage);
    final rawFoods = _mixerFoodKeys(parameters)
        .map((key) {
          var batchKg = _parameterNumber(
            parameters,
            '${key}Mixer${stage}BatchKg',
          );
          if (batchKg <= 0 && baselineBatches is Map) {
            final baseline = baselineBatches['${key}Mixer${stage}BatchKg'];
            if (baseline is num && baseline > 0) {
              batchKg = baseline.toDouble();
            }
          }
          if (batchKg <= 0 && referenceDailyTotalKg > 0 && capacity > 0) {
            final dailyKg = _parameterNumber(
              parameters,
              '${key}Mixer${stage}DailyKg',
            );
            batchKg = dailyKg / referenceDailyTotalKg * capacity;
          }
          if (batchKg <= 0) return null;
          var dryMatter = _parameterNumber(parameters, '${key}DryMatter');
          // Legacy catalog values are fractions; zero means the spreadsheet's
          // minimum usable dry matter assumption.
          if (dryMatter <= 0) dryMatter = 0.01;
          return MixerBatchFoodInput(
            foodKey: key,
            batchKg: batchKg,
            dryMatterPct: dryMatter,
          );
        })
        .whereType<MixerBatchFoodInput>()
        .toList(growable: false);
    if (rawFoods.isEmpty) return null;
    final rawTotal = rawFoods.fold<double>(
      0,
      (sum, food) => sum + food.batchKg,
    );
    final foods = _parameterHasBatchInputs(parameters, stage) ||
            rawTotal <= 0 ||
            capacity <= 0
        ? rawFoods
        : [
            for (final food in rawFoods)
              MixerBatchFoodInput(
                foodKey: food.foodKey,
                batchKg: food.batchKg / rawTotal * capacity,
                dryMatterPct: food.dryMatterPct,
              ),
          ];
    return const MixerBatchCalculator().calculate(
      foods: foods,
      capacityKg: capacity,
      referenceDailyTotalKg: referenceDailyTotalKg,
    );
  }

  bool _parameterHasBatchInputs(
    Map<String, Object?> parameters,
    int stage,
  ) {
    return _mixerFoodKeys(parameters).any(
      (key) => _parameterNumber(parameters, '${key}Mixer${stage}BatchKg') > 0,
    );
  }

  MixerStageSnapshot _buildMixerStage({
    required String name,
    required double capacityKg,
    required List<_MixerSource> sources,
    Map<String, double>? batchByKey,
  }) {
    final totalDailyKg = sources.fold<double>(
      0,
      (sum, source) => sum + source.dailyKg,
    );
    final rows = sources.map((source) {
      final calculatedBatchKg = batchByKey?[source.key] ??
          (totalDailyKg > 0 ? source.dailyKg / totalDailyKg * capacityKg : 0.0);
      final share = capacityKg > 0 ? calculatedBatchKg / capacityKg : 0.0;

      return MixerComponentRow(
        key: source.key,
        label: source.label,
        dailyKg: source.dailyKg,
        batchKg: calculatedBatchKg,
        batchShare: share,
        isPreviousMix: source.isPreviousMix,
      );
    }).toList(growable: false);

    return MixerStageSnapshot(
      name: name,
      capacityKg: capacityKg,
      totalDailyKg: totalDailyKg,
      rows: rows,
    );
  }

  Map<String, Object?> _calculateEntrada(NutritionInputs input) {
    final initialWeightKg = input.initialWeightKg;
    final finalWeightKg = input.finalWeightKg;
    final averageWeightKg = (initialWeightKg + finalWeightKg) / 2;
    final dailyGainKg = input.dailyGainKg;
    final consumptionAdjustment = input.consumptionAdjustmentPct ?? 0;
    final isConfinement =
        input.productionSystem == NutritionProductionSystem.confinement;
    final isDairyCross = input.breed == NutritionBreed.cruzado &&
        input.purpose == NutritionPurpose.leite;
    // Corte preserves the historical crossed-animal coefficients. The dairy
    // profile increases intake and nutrient requirements for the same animal.
    final breedFactor = input.breed == NutritionBreed.cruzado
        ? (isDairyCross ? 1.08 : 1.03)
        : 1.0;
    final purposeFactor = isDairyCross ? 1.08 : 1.0;
    final categoryFactor = switch (input.category) {
      NutritionCategory.female => 0.94,
      NutritionCategory.castratedMale => 0.97,
      NutritionCategory.maleNotCastrated => 1.0,
    };
    final baseDryMatterIntakeKg = input.breed == NutritionBreed.zebuino
        ? -1.7824 +
            0.07765 * math.pow(averageWeightKg, 0.75) +
            4.0415 * dailyGainKg -
            0.8973 * dailyGainKg * dailyGainKg
        : input.purpose == NutritionPurpose.leite
            ? -2.8836 +
                0.08435 * math.pow(averageWeightKg, 0.75) +
                4.5145 * dailyGainKg -
                0.9631 * dailyGainKg * dailyGainKg
            : -0.6273 +
                0.06453 * math.pow(averageWeightKg, 0.75) +
                3.871 * dailyGainKg -
                0.614 * dailyGainKg * dailyGainKg;
    final cmsKg = math.max(
      baseDryMatterIntakeKg * (1 + consumptionAdjustment),
      0,
    );
    final pcvzKg = averageWeightKg * 0.891;
    final gpcvzKg = dailyGainKg * 0.956;
    final pcvzEqKg = pcvzKg * breedFactor * categoryFactor;
    final tdnDietPct = isConfinement ? 0.72 : 0.62;
    final ndtKg = cmsKg * tdnDietPct;
    final digestibleEnergyMcal = ndtKg * 4.409;
    final metabolizableEnergyMcal = digestibleEnergyMcal * 0.82;
    final maintenanceEnergyMcal =
        0.077 * math.pow(math.max(pcvzEqKg, 1), 0.75) * breedFactor;
    final gainEnergyMcal =
        math.max(metabolizableEnergyMcal - maintenanceEnergyMcal, 0);
    final liquidEnergyMcal = metabolizableEnergyMcal * 0.64;
    final maintenanceLiquidEnergyMcal = maintenanceEnergyMcal * 0.64;
    final gainLiquidEnergyMcal = gainEnergyMcal * 0.64;
    final kmPct = metabolizableEnergyMcal > 0
        ? maintenanceEnergyMcal / metabolizableEnergyMcal
        : 0.0;
    final kgPct = metabolizableEnergyMcal > 0
        ? gainEnergyMcal / metabolizableEnergyMcal
        : 0.0;
    final pbG = (averageWeightKg * 1.1 +
            dailyGainKg * 420 +
            (isConfinement ? 80 : 40)) *
        purposeFactor *
        categoryFactor;
    final pdrPct = isDairyCross ? 0.68 : (isConfinement ? 0.62 : 0.66);
    final pdrG = pbG * pdrPct;
    final pbmicG = ndtKg * 120;
    const efMic = 0.64;
    final pndrG = math.max(pbG - pdrG, 0);
    final pndrPct = pbG > 0 ? pndrG / pbG : 0.0;
    final metabolizableProtein = _spreadsheetMetabolizableProtein(input);
    final pmG = metabolizableProtein.total;
    final pmmG = metabolizableProtein.maintenance;
    final pmgG = metabolizableProtein.gain;
    final plgG = pmgG * 0.45;
    final kPct = dailyGainKg > 0 ? pmgG / (dailyGainKg * 1000) : 0.0;

    return {
      'pcjKg': averageWeightKg,
      'pcvzKg': pcvzKg,
      'gpcvzKg': gpcvzKg,
      'pcvzEqKg': pcvzEqKg,
      'cmsKg': cmsKg,
      'eeMaxKg': cmsKg * 0.06,
      'cnfMaxKg': cmsKg * 0.45,
      'fdnMaxKg': cmsKg * (isConfinement ? 0.38 : 0.45),
      'fdnMinKg': cmsKg * (isConfinement ? 0.18 : 0.25),
      'ndtKg': ndtKg,
      'edMcal': digestibleEnergyMcal,
      'emMcal': metabolizableEnergyMcal,
      'emmMcal': maintenanceEnergyMcal,
      'emgMcal': gainEnergyMcal,
      'elMcal': liquidEnergyMcal,
      'elmMcal': maintenanceLiquidEnergyMcal,
      'elgMcal': gainLiquidEnergyMcal,
      'kmPct': kmPct,
      'kgPct': kgPct,
      'pbG': pbG,
      'pdrG': pdrG,
      'pdrPct': pdrPct,
      'pbmicG': pbmicG,
      'efMic': efMic,
      'pndrG': pndrG,
      'pndrPct': pndrPct,
      'pmG': pmG,
      'pmmG': pmmG,
      'pmgG': pmgG,
      'plgG': plgG,
      'kPct': kPct,
      'caG': (0.032 * averageWeightKg + 12 * dailyGainKg) * purposeFactor,
      'pG': (0.018 * averageWeightKg + 7 * dailyGainKg) * purposeFactor,
      'mgG': (0.004 * averageWeightKg + 1.5 * dailyGainKg) * purposeFactor,
      'kG': (0.06 * averageWeightKg + 2 * dailyGainKg) * purposeFactor,
      'naG': (0.015 * averageWeightKg + 1 * dailyGainKg) * purposeFactor,
      'sG': (0.012 * averageWeightKg + 0.8 * dailyGainKg) * purposeFactor,
      'coMg': cmsKg * 0.1,
      'cuMg': cmsKg * 10,
      'feMg': cmsKg * 50,
      'iMg': cmsKg * 0.3,
      'mnMg': cmsKg * 20,
      'seMg': cmsKg * 0.1,
      'znMg': cmsKg * 30,
    };
  }

  ({double total, double maintenance, double gain})
      _spreadsheetMetabolizableProtein(NutritionInputs input) {
    final averageWeightKg = (input.initialWeightKg + input.finalWeightKg) / 2;
    final gpcvzKg = 0.963 * math.pow(input.dailyGainKg, 1.0151);
    final zebuino = input.breed == NutritionBreed.zebuino;
    final confinement =
        input.productionSystem == NutritionProductionSystem.confinement;
    final pcjKg = zebuino
        ? 0.88 * math.pow(averageWeightKg, 1.0175)
        : 0.9664 * math.pow(averageWeightKg, 1.0017);
    final pcvzKg = zebuino
        ? switch (input.category) {
            NutritionCategory.maleNotCastrated =>
              0.8126 * math.pow(pcjKg, 1.0134),
            NutritionCategory.castratedMale => 0.6241 * math.pow(pcjKg, 1.0608),
            NutritionCategory.female => 0.611 * math.pow(pcjKg, 1.0667),
          }
        : switch (input.category) {
            NutritionCategory.maleNotCastrated =>
              0.7248 * math.pow(pcjKg, 1.0314),
            NutritionCategory.castratedMale => 0.6586 * math.pow(pcjKg, 1.0499),
            NutritionCategory.female => 0.6314 * math.pow(pcjKg, 1.0602),
          };
    final pcvzEquivalentKg = zebuino
        ? pcvzKg
        : pcvzKg /
            switch (input.category) {
              NutritionCategory.maleNotCastrated => 560 / 517,
              NutritionCategory.castratedMale => 482 / 517,
              NutritionCategory.female => 417 / 517,
            };
    final liquidGainMcal = (confinement ? 0.061 : 0.052) *
        math.pow(pcvzEquivalentKg, 0.75) *
        math.pow(gpcvzKg, 1.062);
    final liquidGainForProtein = liquidGainMcal;
    final gainEfficiencyDenominator =
        input.category == NutritionCategory.maleNotCastrated
            ? (confinement ? 210.09 : 181.43)
            : confinement
                ? 180.0
                : 181.43;
    final gainEfficiencyAdjustment =
        input.category == NutritionCategory.maleNotCastrated
            ? (confinement ? 10.01 : 2.88)
            : (confinement ? 10.0 : 3.0);
    final liquidGainProtein = gainEfficiencyDenominator * gpcvzKg -
        gainEfficiencyAdjustment * liquidGainForProtein;
    final maintenanceProtein =
        (confinement ? 3.6 : 3.9) * math.pow(pcjKg, 0.75);
    final gainProtein = liquidGainProtein /
        (pcjKg <= 340 ? 84.665 - 0.1179 * pcvzEquivalentKg : 47.4) *
        100;
    return (
      total: maintenanceProtein + gainProtein,
      maintenance: maintenanceProtein,
      gain: gainProtein,
    );
  }

  PbmicSnapshot _calculatePbmic(Map<String, Object?> entrada) {
    final ndtKg = entrada['ndtKg'];
    final pmG = entrada['pmG'];

    if (ndtKg is! num || pmG is! num) {
      return const PbmicSnapshot(a100Kg: null, b100G: null);
    }

    var aKg = (120 * ndtKg + (pmG - 120 * ndtKg * 0.64) / 0.8) / 1000;
    var bG = -53.07 + 304.89 * aKg + 90.79 * ndtKg - 3.13 * ndtKg * ndtKg;

    for (var iteration = 2; iteration <= 100; iteration += 1) {
      aKg = (bG + (pmG - bG * 0.64) / 0.8) / 1000;
      bG = -53.07 + 304.89 * aKg + 90.79 * ndtKg - 3.13 * ndtKg * ndtKg;
    }

    return PbmicSnapshot(a100Kg: aKg.toDouble(), b100G: bG.toDouble());
  }

  FormulationSnapshot _calculateFormulation(
    NutritionInputs input,
    Map<String, Object?> entrada,
    PbmicSnapshot pbmic,
  ) {
    final parameters = input.parameters;
    final cmsKg = _numberFromMap(entrada, 'cmsKg') ?? 0;
    final dietItems = _foodKeys(parameters)
        .map(
          (foodKey) => _DietItem(
            foodKey: foodKey,
            dietDryMatter: _parameterNumber(
              parameters,
              '${foodKey}DietDryMatter',
            ),
            dryMatter: _parameterNumber(parameters, '${foodKey}DryMatter'),
            price: _parameterNumber(parameters, '${foodKey}Price'),
          ),
        )
        .where((item) => item.dietDryMatter > 0)
        .toList(growable: false);
    final totalDietDryMatterPct = dietItems.fold<double>(
      0,
      (sum, item) => sum + item.dietDryMatter,
    );
    final dietDifferencePct = 1 - totalDietDryMatterPct;
    final formulatedDryMatterIntakeKg = cmsKg * totalDietDryMatterPct;
    final originalMatterIntakeKg = dietItems.fold<double>(0, (sum, item) {
      if (item.dryMatter <= 0) {
        return sum;
      }

      return sum + (cmsKg * item.dietDryMatter) / item.dryMatter;
    });
    final costPerDay = dietItems.fold<double>(0, (sum, item) {
      if (item.dryMatter <= 0) {
        return sum;
      }

      return sum + ((cmsKg * item.dietDryMatter) / item.dryMatter) * item.price;
    });
    final costPerKgDryMatter = formulatedDryMatterIntakeKg > 0
        ? costPerDay / formulatedDryMatterIntakeKg
        : null;
    final metabolizableEnergyMcal =
        _spreadsheetMetabolizableEnergy(input, cmsKg);
    final targetDigestibleEnergyMcal = cmsKg > 0
        ? (((metabolizableEnergyMcal / cmsKg) + 0.3032) / 0.9455) * cmsKg
        : 0;
    final targetNdtKg = targetDigestibleEnergyMcal / 4.4;
    final dietDryMatterPct = originalMatterIntakeKg > 0
        ? formulatedDryMatterIntakeKg / originalMatterIntakeKg
        : null;
    final mineralReferences = _spreadsheetMineralReferences(input, cmsKg);
    double? nutrient(String suffix) {
      if (suffix == 'RumenProtein') {
        return _weightedDietProduct(
          parameters,
          dietItems,
          'Protein',
          'RumenProtein',
        );
      }
      if (suffix == 'EffectiveFiber') {
        return _weightedDietProduct(
          parameters,
          dietItems,
          'Fiber',
          'EffectiveFiber',
        );
      }
      return _weightedDietValue(parameters, dietItems, suffix);
    }

    final values = <String, double?>{
      'tdnPct': nutrient('Tdn'),
      'proteinPct': nutrient('Protein'),
      'nnpEquivalentProteinGKg': nutrient('NnpEquivalentProtein'),
      'rumenProteinPct': nutrient('RumenProtein'),
      'rumenProteinToTdnRatio': () {
        final tdn = nutrient('Tdn');
        final pdr = nutrient('RumenProtein');
        if (tdn == null || tdn <= 0 || pdr == null) {
          return null;
        }

        return pdr / tdn;
      }(),
      'fiberPct': nutrient('Fiber'),
      'effectiveFiberPct': nutrient('EffectiveFiber'),
      'etherExtractPct': nutrient('EtherExtract'),
      'calciumPct': _gPerKgToPct(nutrient('Calcium')),
      'phosphorusPct': _gPerKgToPct(nutrient('Phosphorus')),
      'potassiumPct': _gPerKgToPct(nutrient('Potassium')),
      'sulfurPct': _gPerKgToPct(nutrient('Sulfur')),
      'sodiumPct': _gPerKgToPct(nutrient('Sodium')),
      'magnesiumPct': _gPerKgToPct(nutrient('Magnesium')),
      'cobaltPpm': nutrient('Cobalt'),
      'copperPpm': nutrient('Copper'),
      'iodinePpm': nutrient('Iodine'),
      'manganesePpm': nutrient('Manganese'),
      'seleniumMgKg': nutrient('Selenium'),
      'zincPpm': nutrient('Zinc'),
      'chromiumPpm': nutrient('Chromium'),
      'monensinPpm': nutrient('Monensin'),
      'virginiamycinPpm': nutrient('Virginiamycin'),
      'salinomycinPpm': nutrient('Salinomycin'),
      'starchPct': nutrient('Starch'),
      'vitaminAUiKg': nutrient('VitaminA'),
      'targetDryMatterIntakeKg': cmsKg,
      'dryMatterIntakeBodyWeightPct':
          input.initialWeightKg > 0 && input.finalWeightKg > 0
              ? cmsKg / ((input.initialWeightKg + input.finalWeightKg) / 2)
              : null,
      'targetTdnPct': cmsKg > 0 ? targetNdtKg / cmsKg : null,
      'targetProteinPct': cmsKg > 0 ? (pbmic.a100Kg ?? 0) / cmsKg : null,
      'adaptationProteinPct':
          cmsKg > 0 ? ((pbmic.a100Kg ?? 0) / cmsKg) * 1.08 : null,
      'targetRumenProteinPct': cmsKg > 0 ? (nutrient('Tdn') ?? 0) * 0.12 : null,
      'adaptationRumenProteinPct':
          cmsKg > 0 ? (nutrient('Tdn') ?? 0) * 0.12 : null,
      'targetCalciumPct': _spreadsheetCalciumReference(input, cmsKg),
      'targetPhosphorusPct': mineralReferences['phosphorus'],
      'targetPotassiumPct': mineralReferences['potassium'],
      'targetSulfurPct': mineralReferences['sulfur'],
      'targetSodiumPct': mineralReferences['sodium'],
      'targetMagnesiumPct': mineralReferences['magnesium'],
    };
    final customFoodValues = parameters['customFoodValues'];
    if (customFoodValues is Map) {
      final columnKeys = <String>{};
      for (final rawFoodValues in customFoodValues.values) {
        if (rawFoodValues is Map) {
          columnKeys.addAll(rawFoodValues.keys.map((key) => key.toString()));
        }
      }

      for (final columnKey in columnKeys) {
        final level = dietItems.fold<double>(0, (sum, item) {
          final rawFoodValues = customFoodValues[item.foodKey];
          final rawValue =
              rawFoodValues is Map ? rawFoodValues[columnKey] : null;
          return sum + _numberFromValue(rawValue) * item.dietDryMatter;
        });
        values['customFoodColumn.$columnKey'] = level;
      }
    }

    final foodRows = dietItems.map((item) {
      final dryMatterIntakeKgPerDay = cmsKg * item.dietDryMatter;
      final originalMatterIntakeKgPerDay =
          item.dryMatter > 0 ? dryMatterIntakeKgPerDay / item.dryMatter : null;
      final originalMatterSharePct =
          originalMatterIntakeKg > 0 && originalMatterIntakeKgPerDay != null
              ? originalMatterIntakeKgPerDay / originalMatterIntakeKg
              : null;
      final itemCostPerDay = originalMatterIntakeKgPerDay != null
          ? originalMatterIntakeKgPerDay * item.price
          : null;
      final contributions = <String, double?>{
        'tdnPct': _foodContribution(parameters, item, 'Tdn'),
        'proteinPct': _foodContribution(parameters, item, 'Protein'),
        'nnpEquivalentProteinGKg':
            _foodContribution(parameters, item, 'NnpEquivalentProtein'),
        'rumenProteinPct': _foodProductContribution(
          parameters,
          item,
          'Protein',
          'RumenProtein',
        ),
        'fiberPct': _foodContribution(parameters, item, 'Fiber'),
        'effectiveFiberPct': _foodProductContribution(
          parameters,
          item,
          'Fiber',
          'EffectiveFiber',
        ),
        'etherExtractPct': _foodContribution(parameters, item, 'EtherExtract'),
        'calciumGKg': _foodContribution(parameters, item, 'Calcium'),
        'phosphorusGKg': _foodContribution(parameters, item, 'Phosphorus'),
        'potassiumGKg': _foodContribution(parameters, item, 'Potassium'),
        'sulfurGKg': _foodContribution(parameters, item, 'Sulfur'),
        'sodiumGKg': _foodContribution(parameters, item, 'Sodium'),
        'magnesiumGKg': _foodContribution(parameters, item, 'Magnesium'),
        'cobaltMgKg': _foodContribution(parameters, item, 'Cobalt'),
        'copperMgKg': _foodContribution(parameters, item, 'Copper'),
        'iodineMgKg': _foodContribution(parameters, item, 'Iodine'),
        'manganeseMgKg': _foodContribution(parameters, item, 'Manganese'),
        'seleniumMgKg': _foodContribution(parameters, item, 'Selenium'),
        'zincMgKg': _foodContribution(parameters, item, 'Zinc'),
        'chromiumMgKg': _foodContribution(parameters, item, 'Chromium'),
        'monensinMgKg': _foodContribution(parameters, item, 'Monensin'),
        'virginiamycinMgKg':
            _foodContribution(parameters, item, 'Virginiamycin'),
        'salinomycinMgKg': _foodContribution(parameters, item, 'Salinomycin'),
        'starchPct': _foodContribution(parameters, item, 'Starch'),
        'vitaminAUiKg': _foodContribution(parameters, item, 'VitaminA'),
      };

      return FormulationFoodRow(
        foodKey: item.foodKey,
        dietDryMatterPct: item.dietDryMatter,
        dryMatterIntakeKgPerDay: dryMatterIntakeKgPerDay,
        originalMatterIntakeKgPerDay: originalMatterIntakeKgPerDay,
        originalMatterSharePct: originalMatterSharePct,
        costPerDay: itemCostPerDay,
        contributions: contributions,
      );
    }).toList(growable: false);

    return FormulationSnapshot(
      ac49: costPerDay,
      totalDietDryMatterPct: totalDietDryMatterPct,
      dietDifferencePct: dietDifferencePct,
      dryMatterIntakeKg: formulatedDryMatterIntakeKg,
      originalMatterIntakeKg: originalMatterIntakeKg,
      originalMatterDietPct: originalMatterIntakeKg > 0 ? 1 : null,
      costPerKgDryMatter: costPerKgDryMatter,
      costPerDay: costPerDay,
      dietDryMatterPct: dietDryMatterPct,
      foodRows: foodRows,
      values: values,
    );
  }

  Map<String, Object?> _calculateRentability(
    NutritionInputs input,
    FormulationSnapshot formulation,
  ) {
    final days = input.dailyGainKg > 0
        ? math.max(
            (input.finalWeightKg - input.initialWeightKg) / input.dailyGainKg,
            0)
        : 0.0;
    final carcassYield = input.carcassYieldPct / 100;
    final pesoEntradaMA = input.initialWeightKg / 30;
    final pesoSaidaMA = (input.finalWeightKg * carcassYield) / 15;
    final ganhoArroba = math.max(pesoSaidaMA - pesoEntradaMA, 0);
    final hasFormulatedDiet = formulation.foodRows.isNotEmpty;
    final custoAlimentarDiario =
        hasFormulatedDiet ? formulation.costPerDay : null;
    final custoOperacionalDiario = input.operationalCostPerDay;
    final custoAlimentarPeriodo =
        custoAlimentarDiario != null ? custoAlimentarDiario * days : null;
    final custoOperacionalPeriodo = custoOperacionalDiario * days;
    final custoBoiMagro = pesoEntradaMA * input.boiMagroPrice;
    final custoNoPeriodo = custoAlimentarPeriodo != null
        ? custoAlimentarPeriodo + custoOperacionalPeriodo
        : null;
    final custoTotal =
        custoNoPeriodo != null ? custoBoiMagro + custoNoPeriodo : null;
    final receitaBoiGordo = pesoSaidaMA * input.boiGordoPrice;
    final receitaLiquida =
        custoTotal != null ? receitaBoiGordo - custoTotal : null;
    final rentabilidadePeriodoPct =
        custoTotal != null && custoTotal > 0 && receitaLiquida != null
            ? receitaLiquida / custoTotal
            : null;
    final rentabilidadeMesPct = rentabilidadePeriodoPct != null && days > 0
        ? rentabilidadePeriodoPct / (days / 30)
        : null;

    return {
      'pesoEntradaVKg': input.initialWeightKg,
      'pesoEntradaMA': pesoEntradaMA,
      'pesoSaidaVKg': input.finalWeightKg,
      'rendimentoCarcacaPct': input.carcassYieldPct,
      'pesoSaidaMA': pesoSaidaMA,
      'diasEngorda': days,
      'ganhoMedioDiarioKg': input.dailyGainKg,
      'ganhoArroba': ganhoArroba,
      'custoAlimentar': custoAlimentarDiario,
      'custoOperacional': custoOperacionalDiario,
      'custoAlimentarPeriodo': custoAlimentarPeriodo,
      'custoOperacionalPeriodo': custoOperacionalPeriodo,
      'custoArrobaEngordada': custoNoPeriodo != null && ganhoArroba > 0
          ? custoNoPeriodo / ganhoArroba
          : null,
      'precoBoiMagro': input.boiMagroPrice,
      'custoBoiMagro': custoBoiMagro,
      'custoNoPeriodo': custoNoPeriodo,
      'custoTotal': custoTotal,
      'precoBoiGordo': input.boiGordoPrice,
      'receitaBoiGordo': receitaBoiGordo,
      'receitaLiquida': receitaLiquida,
      'rentabilidadePeriodoPct': rentabilidadePeriodoPct,
      'rentabilidadeMesPct': rentabilidadeMesPct,
    };
  }

  double? _weightedDietValue(
    Map<String, Object?> parameters,
    List<_DietItem> dietItems,
    String suffix,
  ) {
    if (dietItems.isEmpty) {
      return null;
    }

    final total = dietItems.fold<double>(
      0,
      (sum, item) =>
          sum +
          _parameterNumber(parameters, '${item.foodKey}$suffix') *
              item.dietDryMatter,
    );

    return total;
  }

  double? _foodContribution(
    Map<String, Object?> parameters,
    _DietItem item,
    String suffix,
  ) {
    if (item.dietDryMatter <= 0) {
      return null;
    }

    final value = _parameterNumber(parameters, '${item.foodKey}$suffix');

    return value > 0 ? value * item.dietDryMatter : null;
  }

  double? _weightedDietProduct(
    Map<String, Object?> parameters,
    List<_DietItem> dietItems,
    String valueSuffix,
    String factorSuffix,
  ) {
    if (dietItems.isEmpty) {
      return null;
    }

    return dietItems.fold<double>(0, (sum, item) {
      final value = _parameterNumber(
        parameters,
        '${item.foodKey}$valueSuffix',
      );
      final factor = _parameterNumber(
        parameters,
        '${item.foodKey}$factorSuffix',
      );
      return sum + value * factor * item.dietDryMatter;
    });
  }

  double? _foodProductContribution(
    Map<String, Object?> parameters,
    _DietItem item,
    String valueSuffix,
    String factorSuffix,
  ) {
    final value = _parameterNumber(parameters, '${item.foodKey}$valueSuffix');
    final factor = _parameterNumber(parameters, '${item.foodKey}$factorSuffix');
    final contribution = value * factor * item.dietDryMatter;

    return contribution > 0 ? contribution : null;
  }

  double _parameterNumber(Map<String, Object?> parameters, String key) {
    final value = parameters[key];

    return _numberFromValue(value);
  }

  double _numberFromValue(Object? value) {
    if (value == null || value == '') {
      return 0;
    }

    if (value is num) {
      final number = value.toDouble();
      return number.isFinite ? number : 0;
    }

    final parsed = _decimalFormatter.parseDecimal(value.toString());

    return parsed != null && parsed.isFinite ? parsed : 0;
  }

  double _spreadsheetMetabolizableEnergy(
    NutritionInputs input,
    double cmsKg,
  ) {
    if (cmsKg <= 0) return 0;
    final averageWeightKg = (input.initialWeightKg + input.finalWeightKg) / 2;
    final gpcvzKg = 0.963 * math.pow(input.dailyGainKg, 1.0151);
    final zebuino = input.breed == NutritionBreed.zebuino;
    final confinement =
        input.productionSystem == NutritionProductionSystem.confinement;
    final pcjKg = zebuino
        ? 0.88 * math.pow(averageWeightKg, 1.0175)
        : 0.9664 * math.pow(averageWeightKg, 1.0017);
    final pcvzConfinementKg = zebuino
        ? switch (input.category) {
            NutritionCategory.maleNotCastrated =>
              0.8126 * math.pow(pcjKg, 1.0134),
            NutritionCategory.castratedMale => 0.6241 * math.pow(pcjKg, 1.0608),
            NutritionCategory.female => 0.611 * math.pow(pcjKg, 1.0667),
          }
        : switch (input.category) {
            NutritionCategory.maleNotCastrated =>
              0.7248 * math.pow(pcjKg, 1.0314),
            NutritionCategory.castratedMale => 0.6586 * math.pow(pcjKg, 1.0499),
            NutritionCategory.female => 0.6314 * math.pow(pcjKg, 1.0602),
          };
    final pcvzEqKg = zebuino
        ? switch (input.category) {
            NutritionCategory.maleNotCastrated => pcvzConfinementKg,
            NutritionCategory.castratedMale => pcvzConfinementKg / 433 * 517,
            NutritionCategory.female => pcvzConfinementKg / 402 * 517,
          }
        : pcvzConfinementKg /
            (input.purpose == NutritionPurpose.leite
                ? switch (input.category) {
                    NutritionCategory.maleNotCastrated => 616 / 517,
                    NutritionCategory.castratedMale => 532 / 517,
                    NutritionCategory.female => 493 / 517,
                  }
                : switch (input.category) {
                    NutritionCategory.maleNotCastrated => 560 / 517,
                    NutritionCategory.castratedMale => 482 / 517,
                    NutritionCategory.female => 417 / 517,
                  });
    final liquidGainMcal = (confinement ? 0.061 : 0.052) *
        math.pow(pcvzEqKg, 0.75) *
        math.pow(gpcvzKg, confinement ? 1.035 : 1.062);
    final gainEfficiency =
        0.327 / (0.539 + 1.14 * math.pow(liquidGainMcal / gpcvzKg, -1.137));

    // Entrada!G94 uses the gain efficiency of the selected breed/purpose.
    final pastureKm = (0.513 + 0.173 * gainEfficiency + 0.1 * gpcvzKg) * 0.92;

    final maintenanceEfficiency = confinement
        ? 0.513 +
            0.173 * gainEfficiency +
            (zebuino
                    ? 0.1
                    : input.purpose == NutritionPurpose.leite
                        ? 0.01
                        : 0.073) *
                gpcvzKg
        : pastureKm;
    final liquidMaintenanceMcal = 0.075 * math.pow(pcvzConfinementKg, 0.75);
    return liquidMaintenanceMcal / maintenanceEfficiency +
        liquidGainMcal / gainEfficiency;
  }

  double? _spreadsheetCalciumReference(
    NutritionInputs input,
    double cmsKg,
  ) {
    if (cmsKg <= 0) return null;
    final averageWeightKg = (input.initialWeightKg + input.finalWeightKg) / 2;
    final gpcvzKg = 0.963 * math.pow(input.dailyGainKg, 1.0151);
    final zebuino = input.breed == NutritionBreed.zebuino;
    final confinement =
        input.productionSystem == NutritionProductionSystem.confinement;
    final pcvzForCalciumKg = confinement
        ? 0.895 * (0.96 * averageWeightKg)
        : 0.863 * (0.96 * averageWeightKg);
    final pcvzEquivalentKg =
        zebuino ? pcvzForCalciumKg / 430 * 440 : pcvzForCalciumKg / 455 * 440;
    final gainCalciumG = gpcvzKg *
        (zebuino
            ? 147 * math.pow(pcvzEquivalentKg, -0.5)
            : 66 * math.pow(pcvzEquivalentKg, -0.32)) /
        0.568;
    final maintenanceCalciumG = (11.7 * averageWeightKg / 1000) / 0.568;
    final entradaCalciumG = maintenanceCalciumG + gainCalciumG;

    // Formulação!AJ17 is in percentage points; the application stores
    // percentages internally as fractions.
    return (entradaCalciumG * cmsKg / 1000) / 100;
  }

  Map<String, double?> _spreadsheetMineralReferences(
    NutritionInputs input,
    double cmsKg,
  ) {
    if (cmsKg <= 0) {
      return {
        'phosphorus': null,
        'potassium': null,
        'sulfur': null,
        'sodium': null,
        'magnesium': null,
      };
    }
    final averageWeightKg = (input.initialWeightKg + input.finalWeightKg) / 2;
    final requirementGpcvzKg = 0.963 * math.pow(input.dailyGainKg, 1.0151);
    final zebuino = input.breed == NutritionBreed.zebuino;
    final confinement =
        input.productionSystem == NutritionProductionSystem.confinement;
    final pcjKg = 0.96 * averageWeightKg;
    final pcvzKg = (confinement ? 0.895 : 0.863) * pcjKg;
    final nutrientPcjKg = zebuino
        ? 0.88 * math.pow(averageWeightKg, 1.0175)
        : 0.9664 * math.pow(averageWeightKg, 1.0017);
    final nutrientPcvzKg = zebuino ? 0.8507 * nutrientPcjKg : pcvzKg;

    final phosphorusGainG = requirementGpcvzKg *
        (zebuino
            ? 38.6 * math.pow(nutrientPcvzKg, -0.36)
            : 25.4 * math.pow(nutrientPcvzKg, -0.25)) /
        0.678;
    final phosphorusMaintenanceG = (13.5 * averageWeightKg / 1000) / 0.678;
    final phosphorusTotalG = phosphorusGainG + phosphorusMaintenanceG;

    final magnesiumGainG = requirementGpcvzKg *
        (zebuino
            ? 0.3466 * math.pow(nutrientPcvzKg, 0.0113)
            : 1.0597 * math.pow(nutrientPcvzKg, -0.2386)) /
        0.355;
    final magnesiumMaintenanceG = (5.9 * averageWeightKg / 1000) / 0.355;
    final magnesiumTotalG = magnesiumGainG + magnesiumMaintenanceG;

    final sodiumGainG = requirementGpcvzKg *
        (zebuino
            ? 5.594 * math.pow(nutrientPcvzKg, -0.2998)
            : 1.977 * math.pow(nutrientPcvzKg, -0.058)) /
        0.371;
    final sodiumMaintenanceG = (6.3 * averageWeightKg / 1000) / 0.371;
    final sodiumTotalG = sodiumGainG + sodiumMaintenanceG;

    final potassiumGainG = requirementGpcvzKg *
        (zebuino
            ? 0.9463 * math.pow(nutrientPcvzKg, 0.1216)
            : 0.3418 * math.pow(nutrientPcvzKg, 0.32)) /
        0.484;
    final potassiumMaintenanceG = (23.5 * averageWeightKg / 1000) / 0.484;
    final potassiumTotalG = potassiumGainG + potassiumMaintenanceG;

    final sulfurTotalG = ((10.4 * averageWeightKg / 1000) +
            (requirementGpcvzKg * (0.03 * math.pow(nutrientPcvzKg, 0.89)))) /
        0.773;

    // Formulação!AJ17:AJ22 are percentage points; internal values are
    // fractions of dry matter.
    return {
      'phosphorus': (phosphorusTotalG * cmsKg / 1000) / 100,
      'potassium': (potassiumTotalG * cmsKg / 1000 * 2) / 100,
      'sulfur': (sulfurTotalG * cmsKg / 1000) / 100,
      'sodium': (sodiumTotalG * cmsKg / 1000) / 100,
      'magnesium': (magnesiumTotalG * cmsKg / 1000) / 100,
    };
  }

  double? _numberFromMap(Map<String, Object?> values, String key) {
    final value = values[key];

    return value is num ? value.toDouble() : null;
  }

  double? _gPerKgToPct(double? value) {
    return value == null ? null : value / 1000;
  }
}

List<String> _foodKeys(Map<String, Object?> parameters) {
  final configuredKeys = parameters['foodKeys'];
  if (configuredKeys is List) {
    final keys = configuredKeys
        .whereType<String>()
        .where((key) => key.trim().isNotEmpty)
        .toSet()
        .toList(growable: false);
    if (keys.isNotEmpty) {
      return keys;
    }
  }
  return foodKeys;
}

List<String> _mixerFoodKeys(Map<String, Object?> parameters) {
  final configuredKeys = parameters['mixerFoodKeys'];
  if (configuredKeys is List) {
    return configuredKeys
        .whereType<String>()
        .where((key) => key.trim().isNotEmpty)
        .toSet()
        .toList(growable: false);
  }

  // Keep saved scenarios created before the mixer had its own selection.
  return _foodKeys(parameters);
}

class _DietItem {
  const _DietItem({
    required this.foodKey,
    required this.dietDryMatter,
    required this.dryMatter,
    required this.price,
  });

  final String foodKey;
  final double dietDryMatter;
  final double dryMatter;
  final double price;
}

class _MixerSource {
  const _MixerSource({
    required this.key,
    required this.label,
    required this.dailyKg,
    this.isPreviousMix = false,
  });

  final String key;
  final String label;
  final double dailyKg;
  final bool isPreviousMix;
}
