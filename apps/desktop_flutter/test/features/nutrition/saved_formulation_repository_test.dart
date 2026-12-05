import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nutribovinos_desktop/features/nutrition/data/saved_formulation_repository.dart';
import 'package:nutribovinos_desktop/features/nutrition/domain/editable_food.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test('saves, lists and deletes formulations in SQLite', () async {
    final directory = await Directory.systemTemp.createTemp(
      'nutribovinos-formulations-',
    );
    final repository = SavedFormulationRepository(
      databasePath: '${directory.path}${Platform.pathSeparator}test.db',
    );
    addTearDown(() async {
      await repository.close();
      await directory.delete(recursive: true);
    });

    final id = await repository.save(
      name: 'Dieta lote 01',
      payload: {
        'formulationFoodKeys': ['cornSilage'],
        'parameters': {'cornSilageDietDryMatter': 0.4},
      },
    );

    final saved = await repository.list();
    expect(saved, hasLength(1));
    expect(saved.single.id, id);
    expect(saved.single.name, 'Dieta lote 01');
    expect(saved.single.payload['formulationFoodKeys'], ['cornSilage']);

    await repository.delete(id);
    expect(await repository.list(), isEmpty);
  });

  test('saves and lists custom foods in SQLite', () async {
    final directory = await Directory.systemTemp.createTemp(
      'nutribovinos-custom-foods-',
    );
    final repository = SavedFormulationRepository(
      databasePath: '${directory.path}${Platform.pathSeparator}test.db',
    );
    addTearDown(() async {
      await repository.close();
      await directory.delete(recursive: true);
    });
    const food = EditableFood(
      key: 'custom_test',
      name: 'Alimento Teste',
      category: 'Concentrado',
      price: '1,25',
      dryMatterPct: '88',
      dietPct: '',
      proteinPct: '20',
      nnpEquivalentProteinGKg: '2810',
    );

    await repository.addCustomFood(food);
    final foods = await repository.listCustomFoods();

    expect(foods, hasLength(1));
    expect(foods.single.key, 'custom_test');
    expect(foods.single.name, 'Alimento Teste');
    expect(foods.single.price, '1,25');
    expect(foods.single.proteinPct, '20');
    expect(foods.single.nnpEquivalentProteinGKg, '2810');
  });

  test('duplicates a formulation with a new independent record', () async {
    final directory = await Directory.systemTemp.createTemp(
      'nutribovinos-formulations-duplicate-',
    );
    final repository = SavedFormulationRepository(
      databasePath: '${directory.path}${Platform.pathSeparator}test.db',
    );
    addTearDown(() async {
      await repository.close();
      await directory.delete(recursive: true);
    });

    final originalId = await repository.save(
      clientName: 'Cliente A',
      name: 'Dieta original',
      payload: {
        'formulationFoodKeys': ['cornSilage'],
      },
    );
    final copyId = await repository.duplicate(
      id: originalId,
      name: 'Dieta cópia',
    );
    final secondCopyId = await repository.duplicate(
      id: originalId,
      name: 'Dieta segunda copia',
    );

    final formulations = await repository.list();
    expect(formulations, hasLength(3));
    final copy = formulations.firstWhere((item) => item.id == copyId);
    final secondCopy =
        formulations.firstWhere((item) => item.id == secondCopyId);
    expect(copy.name, 'Dieta cópia');
    expect(copy.clientName, 'Cliente A');
    expect(copy.payload, {
      'formulationFoodKeys': ['cornSilage']
    });
    expect(copy.id, isNot(originalId));
    expect(secondCopy.name, 'Dieta segunda copia');
    expect(secondCopy.id, isNot(copy.id));
  });

  test('upgrades the formulation database without losing saved data', () async {
    final directory = await Directory.systemTemp.createTemp(
      'nutribovinos-upgrade-',
    );
    final databasePath = '${directory.path}${Platform.pathSeparator}test.db';
    sqfliteFfiInit();
    final oldDatabase = await databaseFactoryFfi.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (database, version) async {
          await database.execute('''
CREATE TABLE formulations (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  payload_json TEXT NOT NULL
)
''');
        },
      ),
    );
    await oldDatabase.insert('formulations', {
      'name': 'Dieta preservada',
      'created_at': '2026-08-11T12:00:00.000Z',
      'updated_at': '2026-08-11T12:00:00.000Z',
      'payload_json': '{}',
    });
    await oldDatabase.close();

    final repository = SavedFormulationRepository(databasePath: databasePath);
    addTearDown(() async {
      await repository.close();
      await directory.delete(recursive: true);
    });

    expect((await repository.list()).single.name, 'Dieta preservada');
    expect(await repository.listCustomFoods(), isEmpty);
  });

  test('does not add the NNP column twice after a partial upgrade', () async {
    final directory = await Directory.systemTemp.createTemp(
      'nutribovinos-partial-upgrade-',
    );
    final databasePath = '${directory.path}${Platform.pathSeparator}test.db';
    sqfliteFfiInit();
    final oldDatabase = await databaseFactoryFfi.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: 3,
        onCreate: (database, version) async {
          await database.execute('''
CREATE TABLE formulations (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  payload_json TEXT NOT NULL
)
''');
          await database.execute('''
CREATE TABLE custom_foods (
  foodKey TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  category TEXT NOT NULL,
  nnpEquivalentProteinGKg TEXT NOT NULL DEFAULT '0',
  createdAt TEXT NOT NULL
)
''');
        },
      ),
    );
    await oldDatabase.close();

    final repository = SavedFormulationRepository(databasePath: databasePath);
    addTearDown(() async {
      await repository.close();
      await directory.delete(recursive: true);
    });

    expect(await repository.listCustomFoods(), isEmpty);
  });
}
