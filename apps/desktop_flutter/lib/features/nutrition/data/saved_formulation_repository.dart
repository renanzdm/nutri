import 'dart:convert';
import 'dart:io';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../domain/editable_food.dart';

class SavedFormulation {
  const SavedFormulation({
    required this.id,
    this.clientName = 'Sem cliente',
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    required this.payload,
  });

  final int id;
  final String clientName;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;
  final Map<String, Object?> payload;
}

abstract interface class NutritionRepository {
  Future<int> save({
    String clientName = 'Sem cliente',
    required String name,
    required Map<String, Object?> payload,
  });

  Future<void> update({
    required int id,
    String clientName = 'Sem cliente',
    required String name,
    required Map<String, Object?> payload,
  });

  Future<int> duplicate({
    required int id,
    required String name,
  });

  Future<List<SavedFormulation>> list();

  Future<void> delete(int id);

  Future<void> addCustomFood(EditableFood food);

  Future<List<EditableFood>> listCustomFoods();

  Future<void> close();
}

class SavedFormulationRepository implements NutritionRepository {
  SavedFormulationRepository({
    required this.databasePath,
    DatabaseFactory? databaseFactory,
  }) : _databaseFactory = databaseFactory ?? databaseFactoryFfi;

  factory SavedFormulationRepository.defaultRepository() {
    final appData = Platform.environment['APPDATA'];
    final basePath = appData != null && appData.trim().isNotEmpty
        ? appData
        : Directory.current.path;
    return SavedFormulationRepository(
      databasePath:
          '$basePath${Platform.pathSeparator}Nutribovinos${Platform.pathSeparator}nutribovinos.db',
    );
  }

  final String databasePath;
  final DatabaseFactory _databaseFactory;
  Database? _database;

  @override
  Future<int> save({
    String clientName = 'Sem cliente',
    required String name,
    required Map<String, Object?> payload,
  }) async {
    final database = await _open();
    final now = DateTime.now().toUtc().toIso8601String();
    return database.insert('formulations', {
      'name': name.trim(),
      'client_name':
          clientName.trim().isEmpty ? 'Sem cliente' : clientName.trim(),
      'created_at': now,
      'updated_at': now,
      'payload_json': jsonEncode(payload),
    });
  }

  @override
  Future<List<SavedFormulation>> list() async {
    final database = await _open();
    final rows = await database.query(
      'formulations',
      orderBy: 'updated_at DESC, id DESC',
    );
    return rows.map(_fromRow).toList(growable: false);
  }

  @override
  Future<void> update({
    required int id,
    String clientName = 'Sem cliente',
    required String name,
    required Map<String, Object?> payload,
  }) async {
    final database = await _open();
    await database.update(
      'formulations',
      {
        'name': name.trim(),
        'client_name':
            clientName.trim().isEmpty ? 'Sem cliente' : clientName.trim(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
        'payload_json': jsonEncode(payload),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<int> duplicate({required int id, required String name}) async {
    final database = await _open();
    final rows = await database.query(
      'formulations',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) {
      throw StateError('Formulação não encontrada.');
    }
    final source = _fromRow(rows.single);
    return save(
      clientName: source.clientName,
      name: name,
      payload: Map<String, Object?>.from(source.payload),
    );
  }

  @override
  Future<void> delete(int id) async {
    final database = await _open();
    await database.delete(
      'formulations',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> addCustomFood(EditableFood food) async {
    final database = await _open();
    final values = food.toJson()..remove('customValues');
    final key = values.remove('key');
    await database.insert('custom_foods', {
      'foodKey': key,
      ...values,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    });
  }

  @override
  Future<List<EditableFood>> listCustomFoods() async {
    final database = await _open();
    final rows = await database.query(
      'custom_foods',
      orderBy: 'category COLLATE NOCASE, name COLLATE NOCASE',
    );
    return rows.map((row) {
      final values = Map<String, Object?>.from(row)
        ..['key'] = row['foodKey']
        ..remove('foodKey')
        ..remove('createdAt');
      return EditableFood.fromJson(values);
    }).toList(growable: false);
  }

  @override
  Future<void> close() async {
    final database = _database;
    _database = null;
    await database?.close();
  }

  Future<Database> _open() async {
    final current = _database;
    if (current != null) {
      return current;
    }

    sqfliteFfiInit();
    await File(databasePath).parent.create(recursive: true);
    final database = await _databaseFactory.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: 4,
        onCreate: (database, version) async {
          await database.execute('''
CREATE TABLE formulations (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  client_name TEXT NOT NULL DEFAULT 'Sem cliente',
  name TEXT NOT NULL,
  created_at TEXT NOT NULL,
  updated_at TEXT NOT NULL,
  payload_json TEXT NOT NULL
)
''');
          await database.execute(
            'CREATE INDEX idx_formulations_updated_at '
            'ON formulations(updated_at DESC)',
          );
          await _createCustomFoodsTable(database);
        },
        onUpgrade: (database, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await _createCustomFoodsTable(database);
          }
          if (oldVersion < 3) {
            await database.execute(
              "ALTER TABLE formulations ADD COLUMN client_name TEXT NOT NULL DEFAULT 'Sem cliente'",
            );
          }
          if (oldVersion >= 2 && oldVersion < 4) {
            await _addCustomFoodNnpColumnIfMissing(database);
          }
        },
      ),
    );
    _database = database;
    return database;
  }

  Future<void> _createCustomFoodsTable(Database database) async {
    const columns = <String>[
      'price',
      'dryMatterPct',
      'dietPct',
      'mixer1DailyKg',
      'mixer2DailyKg',
      'mixer3DailyKg',
      'tdnPct',
      'proteinPct',
      'nnpEquivalentProteinGKg',
      'rumenProteinPct',
      'fiberPct',
      'effectiveFiberPct',
      'etherExtractPct',
      'calciumGKg',
      'phosphorusGKg',
      'potassiumGKg',
      'sulfurGKg',
      'sodiumGKg',
      'magnesiumGKg',
      'cobaltMgKg',
      'copperMgKg',
      'iodineMgKg',
      'manganeseMgKg',
      'seleniumMgKg',
      'zincMgKg',
      'chromiumMgKg',
      'monensinMgKg',
      'virginiamycinMgKg',
      'salinomycinMgKg',
      'starchPct',
      'vitaminAUiKg',
    ];
    final valueColumns = columns.map((column) => '$column TEXT NOT NULL');
    await database.execute('''
CREATE TABLE custom_foods (
  foodKey TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  category TEXT NOT NULL,
  ${valueColumns.join(',\n  ')},
  createdAt TEXT NOT NULL
)
''');
    await database.execute(
      'CREATE INDEX idx_custom_foods_name ON custom_foods(name COLLATE NOCASE)',
    );
  }

  Future<void> _addCustomFoodNnpColumnIfMissing(Database database) async {
    final columns = await database.rawQuery('PRAGMA table_info(custom_foods)');
    final hasNnpColumn = columns.any(
      (column) => column['name']?.toString() == 'nnpEquivalentProteinGKg',
    );
    if (hasNnpColumn) {
      return;
    }

    await database.execute(
      "ALTER TABLE custom_foods ADD COLUMN nnpEquivalentProteinGKg TEXT NOT NULL DEFAULT '0'",
    );
  }

  SavedFormulation _fromRow(Map<String, Object?> row) {
    final decoded = jsonDecode(row['payload_json']! as String);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Dados da formulação salvos são inválidos.');
    }
    return SavedFormulation(
      id: row['id']! as int,
      clientName: row['client_name']?.toString() ?? 'Sem cliente',
      name: row['name']! as String,
      createdAt: DateTime.parse(row['created_at']! as String).toLocal(),
      updatedAt: DateTime.parse(row['updated_at']! as String).toLocal(),
      payload: decoded.map((key, value) => MapEntry(key, value)),
    );
  }
}
