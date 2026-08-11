import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/editable_food.dart';
import '../domain/nutrition_constants.dart';

class NutritionCatalogLoader {
  const NutritionCatalogLoader({AssetBundle? bundle}) : _bundle = bundle;

  static const assetPath = 'assets/data/nutrition_catalog.json';

  final AssetBundle? _bundle;

  Future<List<EditableFood>> load() async {
    final raw = await (_bundle ?? rootBundle).loadString(assetPath);
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic> || decoded['schemaVersion'] != 2) {
      throw const FormatException('Catalogo nutricional com formato invalido.');
    }

    final foodsJson = decoded['foods'];
    if (foodsJson is! List) {
      throw const FormatException('Lista de alimentos ausente no catalogo.');
    }

    final foods = foodsJson.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Alimento invalido no catalogo.');
      }
      return EditableFood.fromJson(item);
    }).toList(growable: false);
    final keys = foods.map((food) => food.key).toSet();
    final requiredKeys = foodKeys.toSet();
    if (foods.isEmpty ||
        keys.length != foods.length ||
        !keys.containsAll(requiredKeys) ||
        !requiredKeys.containsAll(keys)) {
      throw const FormatException('Chaves de alimentos vazias ou duplicadas.');
    }
    if (foods.any(
      (food) =>
          food.key.trim().isEmpty ||
          food.name.trim().isEmpty ||
          food.category.trim().isEmpty,
    )) {
      throw const FormatException('Alimento sem identificacao no catalogo.');
    }

    return foods;
  }
}
