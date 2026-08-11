import 'dart:convert';
import 'dart:io';

import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class SavedFormulation {
  const SavedFormulation({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    required this.payload,
  });

  final int id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;
  final Map<String, Object?> payload;
}

class SavedFormulationRepository {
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

  Future<int> save({
    required String name,
    required Map<String, Object?> payload,
  }) async {
    final database = await _open();
    final now = DateTime.now().toUtc().toIso8601String();
    return database.insert('formulations', {
      'name': name.trim(),
      'created_at': now,
      'updated_at': now,
      'payload_json': jsonEncode(payload),
    });
  }

  Future<List<SavedFormulation>> list() async {
    final database = await _open();
    final rows = await database.query(
      'formulations',
      orderBy: 'updated_at DESC, id DESC',
    );
    return rows.map(_fromRow).toList(growable: false);
  }

  Future<void> delete(int id) async {
    final database = await _open();
    await database.delete(
      'formulations',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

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
          await database.execute(
            'CREATE INDEX idx_formulations_updated_at '
            'ON formulations(updated_at DESC)',
          );
        },
      ),
    );
    _database = database;
    return database;
  }

  SavedFormulation _fromRow(Map<String, Object?> row) {
    final decoded = jsonDecode(row['payload_json']! as String);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Dados da formulacao salvos sao invalidos.');
    }
    return SavedFormulation(
      id: row['id']! as int,
      name: row['name']! as String,
      createdAt: DateTime.parse(row['created_at']! as String).toLocal(),
      updatedAt: DateTime.parse(row['updated_at']! as String).toLocal(),
      payload: decoded.map((key, value) => MapEntry(key, value)),
    );
  }
}
