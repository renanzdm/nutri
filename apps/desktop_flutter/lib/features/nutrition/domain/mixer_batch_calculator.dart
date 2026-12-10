class MixerBatchFoodInput {
  const MixerBatchFoodInput({
    required this.foodKey,
    required this.batchKg,
    required this.dryMatterPct,
  });

  final String foodKey;
  final double batchKg;
  final double dryMatterPct;
}

class MixerBatchCalculation {
  const MixerBatchCalculation({
    required this.totalBatchKg,
    required this.totalDryMatterKg,
    required this.capacityKg,
    required this.participationByFood,
    required this.pendingKg,
    required this.excessKg,
    required this.invalidDryMatterFoodKeys,
  });

  final double totalBatchKg;
  final double totalDryMatterKg;
  final double capacityKg;
  final Map<String, double> participationByFood;
  final double pendingKg;
  final double excessKg;
  final List<String> invalidDryMatterFoodKeys;

  bool get isComplete =>
      capacityKg > 0 && pendingKg.abs() < 0.0001 && excessKg == 0;

  bool get isOverCapacity => excessKg > 0.0001;
}

class MixerBatchCalculator {
  const MixerBatchCalculator();

  MixerBatchCalculation calculate({
    required Iterable<MixerBatchFoodInput> foods,
    required double capacityKg,
  }) {
    final inputs = foods
        .map(
          (food) => MixerBatchFoodInput(
            foodKey: food.foodKey,
            batchKg:
                food.batchKg.isFinite && food.batchKg > 0 ? food.batchKg : 0,
            dryMatterPct: food.dryMatterPct.isFinite ? food.dryMatterPct : 0,
          ),
        )
        .toList(growable: false);
    final totalBatchKg = inputs.fold<double>(
      0,
      (sum, food) => sum + food.batchKg,
    );
    final invalidDryMatterFoodKeys = inputs
        .where((food) => food.batchKg > 0 && food.dryMatterPct <= 0)
        .map((food) => food.foodKey)
        .toList(growable: false);
    final dryMatterByFood = <String, double>{};
    for (final food in inputs) {
      final dryMatterKg = food.batchKg * food.dryMatterPct / 100;
      if (dryMatterKg > 0) {
        dryMatterByFood[food.foodKey] = dryMatterKg;
      }
    }
    final totalDryMatterKg = dryMatterByFood.values.fold<double>(
      0,
      (sum, value) => sum + value,
    );
    final participationByFood = <String, double>{
      for (final entry in dryMatterByFood.entries)
        entry.key: totalDryMatterKg > 0 ? entry.value / totalDryMatterKg : 0,
    };
    final pendingKg =
        capacityKg > totalBatchKg ? capacityKg - totalBatchKg : 0.0;
    final excessKg =
        totalBatchKg > capacityKg ? totalBatchKg - capacityKg : 0.0;

    return MixerBatchCalculation(
      totalBatchKg: totalBatchKg,
      totalDryMatterKg: totalDryMatterKg,
      capacityKg: capacityKg,
      participationByFood: participationByFood,
      pendingKg: pendingKg,
      excessKg: excessKg,
      invalidDryMatterFoodKeys: invalidDryMatterFoodKeys,
    );
  }
}
