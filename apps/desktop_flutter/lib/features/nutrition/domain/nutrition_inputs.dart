enum NutritionBreed {
  zebuino,
  cruzado;
}

enum NutritionPurpose {
  corte,
  leite;
}

enum NutritionCategory {
  maleNotCastrated,
  castratedMale,
  female;
}

enum NutritionProductionSystem {
  pasture,
  confinement;
}

class NutritionInputs {
  const NutritionInputs({
    required this.breed,
    this.purpose = NutritionPurpose.corte,
    required this.category,
    required this.productionSystem,
    required this.initialWeightKg,
    required this.finalWeightKg,
    required this.dailyGainKg,
    required this.carcassYieldPct,
    required this.boiMagroPrice,
    required this.boiGordoPrice,
    required this.operationalCostPerDay,
    this.consumptionAdjustmentPct,
    this.parameters = const {},
  });

  final NutritionBreed breed;
  final NutritionPurpose purpose;
  final NutritionCategory category;
  final NutritionProductionSystem productionSystem;
  final double initialWeightKg;
  final double finalWeightKg;
  final double dailyGainKg;
  final double? consumptionAdjustmentPct;
  final double carcassYieldPct;
  final double boiMagroPrice;
  final double boiGordoPrice;
  final double operationalCostPerDay;
  final Map<String, Object?> parameters;
}
