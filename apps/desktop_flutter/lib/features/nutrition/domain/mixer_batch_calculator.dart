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

class MixerBatchResult {
  const MixerBatchResult({
    required this.capacityKg,
    required this.totalBatchKg,
    required this.totalDryMatterKg,
    required this.participationByFood,
    required this.batchParticipationByFood,
    required this.referenceDailyTotalKg,
    required this.batchByFood,
    required this.invalidDryMatterFoodKeys,
  });

  final double capacityKg;
  final double totalBatchKg;
  final double totalDryMatterKg;
  final Map<String, double> participationByFood;
  final Map<String, double> batchParticipationByFood;
  final double referenceDailyTotalKg;
  final Map<String, double> batchByFood;
  final List<String> invalidDryMatterFoodKeys;

  double get pendingKg =>
      capacityKg > totalBatchKg ? capacityKg - totalBatchKg : 0;

  double get excessKg =>
      totalBatchKg > capacityKg ? totalBatchKg - capacityKg : 0;

  bool get isOverCapacity => excessKg > 0;

  bool get isComplete =>
      capacityKg > 0 &&
      pendingKg == 0 &&
      excessKg == 0 &&
      invalidDryMatterFoodKeys.isEmpty;
}

class MixerBatchCalculator {
  const MixerBatchCalculator();

  MixerBatchResult calculate({
    required List<MixerBatchFoodInput> foods,
    required double capacityKg,
    double referenceDailyTotalKg = 0,
  }) {
    final totalBatchKg = foods.fold<double>(
      0,
      (sum, food) => sum + (food.batchKg > 0 ? food.batchKg : 0),
    );
    final invalid = <String>[];
    final dryMatterByFood = <String, double>{};
    for (final food in foods) {
      if (food.batchKg <= 0) continue;
      final dryMatter =
          food.dryMatterPct > 1 ? food.dryMatterPct / 100 : food.dryMatterPct;
      if (!dryMatter.isFinite || dryMatter <= 0) {
        invalid.add(food.foodKey);
        continue;
      }
      dryMatterByFood[food.foodKey] = food.batchKg * dryMatter;
    }
    final totalDryMatterKg = dryMatterByFood.values.fold<double>(
      0,
      (sum, value) => sum + value,
    );
    final participation = totalDryMatterKg > 0
        ? <String, double>{
            for (final entry in dryMatterByFood.entries)
              entry.key: entry.value / totalDryMatterKg,
          }
        : <String, double>{};
    final batchParticipation = totalBatchKg > 0
        ? <String, double>{
            for (final food in foods)
              if (food.batchKg > 0)
                food.foodKey: food.batchKg / totalBatchKg,
          }
        : <String, double>{};
    return MixerBatchResult(
      capacityKg: capacityKg,
      totalBatchKg: totalBatchKg,
      totalDryMatterKg: totalDryMatterKg,
      participationByFood: participation,
      batchParticipationByFood: batchParticipation,
      referenceDailyTotalKg: referenceDailyTotalKg,
      batchByFood: {
        for (final food in foods)
          if (food.batchKg > 0) food.foodKey: food.batchKg,
      },
      invalidDryMatterFoodKeys: List.unmodifiable(invalid),
    );
  }
}
