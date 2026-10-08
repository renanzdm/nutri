import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nutribovinos_desktop/features/nutrition/data/nutrition_local_store.dart';

void main() {
  test('saves and loads local nutrition parameters as JSON', () async {
    final tempDir = await Directory.systemTemp.createTemp('nutribovinos_test_');
    final store = NutritionLocalStore(
      filePath: '${tempDir.path}${Platform.pathSeparator}nutrition.json',
    );

    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    await store.saveParameters({
      'cornSilageDietDryMatter': 0.4,
      'cornSilagePrice': 0.25,
      'notes': 'cenario local',
    });

    final loaded = await store.loadParameters();

    expect(loaded['cornSilageDietDryMatter'], 0.4);
    expect(loaded['cornSilagePrice'], 0.25);
    expect(loaded['notes'], 'cenario local');
  });

  test('loads an empty profile file as an empty profile', () async {
    final tempDir = await Directory.systemTemp.createTemp('nutribovinos_test_');
    final path = '${tempDir.path}${Platform.pathSeparator}nutrition.json';
    await File(path).writeAsString('');
    final store = NutritionLocalStore(filePath: path);

    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    expect(await store.loadProfile(), isEmpty);
  });
}
