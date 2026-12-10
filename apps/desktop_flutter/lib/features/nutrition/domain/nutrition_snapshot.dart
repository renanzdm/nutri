import 'mixer_batch_calculator.dart';

class NutritionCalculationResult {
  const NutritionCalculationResult({
    required this.calculationEngine,
    required this.inputs,
    required this.snapshot,
  });

  final String calculationEngine;
  final Object inputs;
  final NutritionSnapshot snapshot;
}

class NutritionSnapshot {
  const NutritionSnapshot({
    required this.entrada,
    required this.pbmic,
    required this.formulation,
    required this.mixer,
    required this.rentability,
  });

  final Map<String, Object?> entrada;
  final PbmicSnapshot pbmic;
  final FormulationSnapshot formulation;
  final MixerSnapshot mixer;
  final Map<String, Object?> rentability;
}

class MixerSnapshot {
  const MixerSnapshot({
    required this.referenceOriginalMatterKg,
    required this.directIngredientsTotalKg,
    required this.differenceToDietKg,
    required this.allocations,
    required this.stage1,
    required this.stage2,
    required this.stage3,
    required this.selectedStage,
    required this.selectedBatch,
  });

  final double? referenceOriginalMatterKg;
  final double directIngredientsTotalKg;
  final double? differenceToDietKg;
  final List<MixerFoodAllocation> allocations;
  final MixerStageSnapshot stage1;
  final MixerStageSnapshot stage2;
  final MixerStageSnapshot stage3;
  final int selectedStage;
  final MixerBatchCalculation? selectedBatch;
}

class MixerStageSnapshot {
  const MixerStageSnapshot({
    required this.name,
    required this.capacityKg,
    required this.totalDailyKg,
    required this.rows,
  });

  final String name;
  final double capacityKg;
  final double totalDailyKg;
  final List<MixerComponentRow> rows;

  double get batchTotalKg => rows.fold(0, (sum, row) => sum + row.batchKg);
  double get batchShareTotal =>
      rows.fold(0, (sum, row) => sum + row.batchShare);
}

class MixerFoodAllocation {
  const MixerFoodAllocation({
    required this.foodKey,
    required this.referenceDailyKg,
    required this.stage1DailyKg,
    required this.stage2DailyKg,
    required this.stage3DailyKg,
  });

  final String foodKey;
  final double referenceDailyKg;
  final double stage1DailyKg;
  final double stage2DailyKg;
  final double stage3DailyKg;

  double get allocatedDailyKg => stage1DailyKg + stage2DailyKg + stage3DailyKg;
  double get differenceKg => referenceDailyKg - allocatedDailyKg;
}

class MixerComponentRow {
  const MixerComponentRow({
    required this.key,
    required this.label,
    required this.dailyKg,
    required this.batchKg,
    required this.batchShare,
    this.isPreviousMix = false,
  });

  final String key;
  final String label;
  final double dailyKg;
  final double batchKg;
  final double batchShare;
  final bool isPreviousMix;
}

class PbmicSnapshot {
  const PbmicSnapshot({
    required this.a100Kg,
    required this.b100G,
  });

  final double? a100Kg;
  final double? b100G;
}

class FormulationSnapshot {
  const FormulationSnapshot({
    required this.ac49,
    required this.totalDietDryMatterPct,
    required this.dietDifferencePct,
    required this.dryMatterIntakeKg,
    required this.originalMatterIntakeKg,
    required this.originalMatterDietPct,
    required this.costPerKgDryMatter,
    required this.costPerDay,
    required this.dietDryMatterPct,
    required this.foodRows,
    required this.values,
  });

  final double? ac49;
  final double? totalDietDryMatterPct;
  final double? dietDifferencePct;
  final double? dryMatterIntakeKg;
  final double? originalMatterIntakeKg;
  final double? originalMatterDietPct;
  final double? costPerKgDryMatter;
  final double? costPerDay;
  final double? dietDryMatterPct;
  final List<FormulationFoodRow> foodRows;
  final Map<String, double?> values;

  double? operator [](String key) {
    return switch (key) {
      'ac49' => ac49,
      'totalDietDryMatterPct' => totalDietDryMatterPct,
      'dietDifferencePct' => dietDifferencePct,
      'dryMatterIntakeKg' => dryMatterIntakeKg,
      'originalMatterIntakeKg' => originalMatterIntakeKg,
      'originalMatterDietPct' => originalMatterDietPct,
      'costPerKgDryMatter' => costPerKgDryMatter,
      'costPerDay' => costPerDay,
      'dietDryMatterPct' => dietDryMatterPct,
      _ => values[key],
    };
  }
}

class FormulationFoodRow {
  const FormulationFoodRow({
    required this.foodKey,
    required this.dietDryMatterPct,
    required this.dryMatterIntakeKgPerDay,
    required this.originalMatterIntakeKgPerDay,
    required this.originalMatterSharePct,
    required this.costPerDay,
    required this.contributions,
  });

  final String foodKey;
  final double dietDryMatterPct;
  final double dryMatterIntakeKgPerDay;
  final double? originalMatterIntakeKgPerDay;
  final double? originalMatterSharePct;
  final double? costPerDay;
  final Map<String, double?> contributions;

  double? operator [](String key) => contributions[key];
}
