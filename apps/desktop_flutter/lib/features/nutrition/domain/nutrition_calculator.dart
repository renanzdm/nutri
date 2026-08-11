import 'dart:math' as math;

import 'nutrition_constants.dart';
import 'nutrition_inputs.dart';
import 'nutrition_snapshot.dart';

class NutritionCalculator {
  const NutritionCalculator();

  NutritionCalculationResult calculate(NutritionInputs input) {
    final entrada = _calculateEntrada(input);
    final pbmic = _calculatePbmic(entrada);
    final formulation = _calculateFormulation(input, entrada);
    final mixer = _calculateMixer(input, formulation);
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
    NutritionInputs input,
    FormulationSnapshot formulation,
  ) {
    final parameters = input.parameters;
    final referenceByFood = <String, double>{
      for (final row in formulation.foodRows)
        row.foodKey: row.originalMatterIntakeKgPerDay ?? 0,
    };
    final allocations = _foodKeys(parameters)
        .map(
          (key) => MixerFoodAllocation(
            foodKey: key,
            referenceDailyKg: referenceByFood[key] ?? 0,
            stage1DailyKg: _parameterNumber(parameters, '${key}Mixer1DailyKg'),
            stage2DailyKg: _parameterNumber(parameters, '${key}Mixer2DailyKg'),
            stage3DailyKg: _parameterNumber(parameters, '${key}Mixer3DailyKg'),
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
    );
    final stage3 = _buildMixerStage(
      name: 'Misturador 3',
      capacityKg: _parameterNumber(parameters, 'mixer3CapacityKg'),
      sources: [
        ...directSources(3),
        if (stage1.totalDailyKg > 0)
          _MixerSource(
            key: 'mixer1',
            label: 'Misturador 1',
            dailyKg: stage1.totalDailyKg,
            isPreviousMix: true,
          ),
        if (stage2.totalDailyKg > 0)
          _MixerSource(
            key: 'mixer2',
            label: 'Misturador 2',
            dailyKg: stage2.totalDailyKg,
            isPreviousMix: true,
          ),
      ],
    );
    final directIngredientsTotalKg = allocations.fold<double>(
      0,
      (sum, allocation) => sum + allocation.allocatedDailyKg,
    );
    final referenceOriginalMatterKg = formulation.originalMatterIntakeKg;

    return MixerSnapshot(
      referenceOriginalMatterKg: referenceOriginalMatterKg,
      directIngredientsTotalKg: directIngredientsTotalKg,
      differenceToDietKg: referenceOriginalMatterKg == null
          ? null
          : referenceOriginalMatterKg - directIngredientsTotalKg,
      allocations: allocations,
      stage1: stage1,
      stage2: stage2,
      stage3: stage3,
    );
  }

  MixerStageSnapshot _buildMixerStage({
    required String name,
    required double capacityKg,
    required List<_MixerSource> sources,
  }) {
    final totalDailyKg = sources.fold<double>(
      0,
      (sum, source) => sum + source.dailyKg,
    );
    final rows = sources.map((source) {
      final share = totalDailyKg > 0 ? source.dailyKg / totalDailyKg : 0.0;

      return MixerComponentRow(
        key: source.key,
        label: source.label,
        dailyKg: source.dailyKg,
        batchKg: share * capacityKg,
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
    final breedFactor = input.breed == NutritionBreed.cruzado ? 1.03 : 1.0;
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
        categoryFactor;
    final pdrPct = isConfinement ? 0.62 : 0.66;
    final pdrG = pbG * pdrPct;
    final pbmicG = ndtKg * 120;
    const efMic = 0.64;
    final pndrG = math.max(pbG - pdrG, 0);
    final pndrPct = pbG > 0 ? pndrG / pbG : 0.0;
    final pmG = pbG * 0.72;
    final pmmG = averageWeightKg * 0.42;
    final pmgG = math.max(pmG - pmmG, 0);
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
      'caG': 0.032 * averageWeightKg + 12 * dailyGainKg,
      'pG': 0.018 * averageWeightKg + 7 * dailyGainKg,
      'mgG': 0.004 * averageWeightKg + 1.5 * dailyGainKg,
      'kG': 0.06 * averageWeightKg + 2 * dailyGainKg,
      'naG': 0.015 * averageWeightKg + 1 * dailyGainKg,
      'sG': 0.012 * averageWeightKg + 0.8 * dailyGainKg,
      'coMg': cmsKg * 0.1,
      'cuMg': cmsKg * 10,
      'feMg': cmsKg * 50,
      'iMg': cmsKg * 0.3,
      'mnMg': cmsKg * 20,
      'seMg': cmsKg * 0.1,
      'znMg': cmsKg * 30,
    };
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
    final dietDryMatterPct = originalMatterIntakeKg > 0
        ? formulatedDryMatterIntakeKg / originalMatterIntakeKg
        : null;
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
      'targetTdnPct':
          cmsKg > 0 ? (_numberFromMap(entrada, 'ndtKg') ?? 0) / cmsKg : null,
      'targetProteinPct': cmsKg > 0
          ? ((_numberFromMap(entrada, 'pbG') ?? 0) / 1000) / cmsKg
          : null,
      'adaptationProteinPct': 0.12,
      'targetRumenProteinPct': cmsKg > 0
          ? ((_numberFromMap(entrada, 'pdrG') ?? 0) / 1000) / cmsKg
          : null,
      'adaptationRumenProteinPct': 0.08,
      'targetCalciumPct': _gRequirementToDietPct(entrada['caG'], cmsKg),
      'targetPhosphorusPct': _gRequirementToDietPct(entrada['pG'], cmsKg),
      'targetPotassiumPct': _gRequirementToDietPct(entrada['kG'], cmsKg),
      'targetSulfurPct': _gRequirementToDietPct(entrada['sG'], cmsKg),
      'targetSodiumPct': _gRequirementToDietPct(entrada['naG'], cmsKg),
      'targetMagnesiumPct': _gRequirementToDietPct(entrada['mgG'], cmsKg),
    };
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

    if (value == null || value == '') {
      return 0;
    }

    if (value is num) {
      return value.toDouble();
    }

    final parsed = double.tryParse(value.toString().replaceAll(',', '.'));

    return parsed != null && parsed.isFinite ? parsed : 0;
  }

  double? _numberFromMap(Map<String, Object?> values, String key) {
    final value = values[key];

    return value is num ? value.toDouble() : null;
  }

  double? _gPerKgToPct(double? value) {
    return value == null ? null : value / 1000;
  }

  double? _gRequirementToDietPct(Object? value, double cmsKg) {
    if (value is! num || cmsKg <= 0) {
      return null;
    }

    return value / 1000 / cmsKg;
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
