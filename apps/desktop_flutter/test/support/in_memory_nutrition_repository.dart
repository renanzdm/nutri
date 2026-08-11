import 'package:nutribovinos_desktop/features/nutrition/data/saved_formulation_repository.dart';
import 'package:nutribovinos_desktop/features/nutrition/domain/editable_food.dart';

class InMemoryNutritionRepository implements NutritionRepository {
  final List<SavedFormulation> _formulations = [];
  final List<EditableFood> _foods = [];
  int _nextId = 1;

  @override
  Future<void> addCustomFood(EditableFood food) async => _foods.add(food);

  @override
  Future<void> close() async {}

  @override
  Future<void> delete(int id) async {
    _formulations.removeWhere((formulation) => formulation.id == id);
  }

  @override
  Future<List<SavedFormulation>> list() async =>
      List.unmodifiable(_formulations);

  @override
  Future<List<EditableFood>> listCustomFoods() async =>
      List.unmodifiable(_foods);

  @override
  Future<int> save({
    required String name,
    required Map<String, Object?> payload,
  }) async {
    final id = _nextId++;
    final now = DateTime.now();
    _formulations.add(
      SavedFormulation(
        id: id,
        name: name,
        createdAt: now,
        updatedAt: now,
        payload: payload,
      ),
    );
    return id;
  }
}
