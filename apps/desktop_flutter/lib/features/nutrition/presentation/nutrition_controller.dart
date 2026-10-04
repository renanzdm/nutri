import 'package:flutter/foundation.dart';

import '../domain/nutrition_calculator.dart';
import '../domain/nutrition_inputs.dart';
import '../domain/nutrition_snapshot.dart';

/// Estado e orquestração do cálculo nutricional, independente da interface.
class NutritionController extends ChangeNotifier {
  NutritionController(
      {NutritionCalculator calculator = const NutritionCalculator()})
      : _calculator = calculator;

  final NutritionCalculator _calculator;
  NutritionBreed _breed = NutritionBreed.zebuino;
  NutritionPurpose _purpose = NutritionPurpose.corte;
  NutritionCategory _category = NutritionCategory.maleNotCastrated;
  NutritionProductionSystem _productionSystem =
      NutritionProductionSystem.pasture;
  bool _isFinalDiet = true;
  NutritionCalculationResult? _result;

  NutritionBreed get breed => _breed;
  NutritionPurpose get purpose => _purpose;
  NutritionCategory get category => _category;
  NutritionProductionSystem get productionSystem => _productionSystem;
  bool get isFinalDiet => _isFinalDiet;
  NutritionCalculationResult? get result => _result;

  void setBreed(NutritionBreed value) {
    if (_breed == value) return;
    _breed = value;
    notifyListeners();
  }

  void setPurpose(NutritionPurpose value) {
    if (_purpose == value) return;
    _purpose = value;
    notifyListeners();
  }

  void setCategory(NutritionCategory value) {
    if (_category == value) return;
    _category = value;
    notifyListeners();
  }

  void setProductionSystem(NutritionProductionSystem value) {
    if (_productionSystem == value) return;
    _productionSystem = value;
    notifyListeners();
  }

  void setDietStage(bool isFinal) {
    if (_isFinalDiet == isFinal) return;
    _isFinalDiet = isFinal;
    notifyListeners();
  }

  NutritionCalculationResult calculate(NutritionInputs inputs) {
    _result = _calculator.calculate(inputs);
    notifyListeners();
    return _result!;
  }
}
