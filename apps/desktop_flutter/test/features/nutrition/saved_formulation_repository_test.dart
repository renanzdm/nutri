import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nutribovinos_desktop/features/nutrition/data/saved_formulation_repository.dart';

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
}
