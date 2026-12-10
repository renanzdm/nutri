import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nutribovinos_desktop/features/nutrition/data/generated_report_store.dart';

void main() {
  test('loads an empty report index as an empty list', () async {
    final tempDir =
        await Directory.systemTemp.createTemp('nutribovinos_reports_');
    final path = '${tempDir.path}${Platform.pathSeparator}reports.json';
    await File(path).writeAsString('');
    final store = GeneratedReportStore(filePath: path);

    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    expect(await store.list(), isEmpty);
  });

  test('removes a report from the index without deleting the file', () async {
    final tempDir =
        await Directory.systemTemp.createTemp('nutribovinos_reports_');
    final path = '${tempDir.path}${Platform.pathSeparator}reports.json';
    final store = GeneratedReportStore(filePath: path);

    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    await store.add(fileName: 'primeiro.pdf', path: 'C:/primeiro.pdf');
    await store.add(fileName: 'segundo.pdf', path: 'C:/segundo.pdf');
    final reports = await store.list();

    await store.remove(reports.first.id);

    final remaining = await store.list();
    expect(remaining, hasLength(1));
    expect(remaining.single.fileName, 'primeiro.pdf');
  });

  test('renames the PDF and updates its path in the index', () async {
    final tempDir =
        await Directory.systemTemp.createTemp('nutribovinos_reports_');
    final path = '${tempDir.path}${Platform.pathSeparator}reports.json';
    final oldPath = '${tempDir.path}${Platform.pathSeparator}original.pdf';
    await File(oldPath).writeAsString('pdf');
    final store = GeneratedReportStore(filePath: path);

    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    await store.add(fileName: 'original.pdf', path: oldPath);
    final report = (await store.list()).single;
    await store.rename(report.id, 'renomeado.pdf');

    final renamedPath = '${tempDir.path}${Platform.pathSeparator}renomeado.pdf';
    final renamed = (await store.list()).single;
    expect(renamed.fileName, 'renomeado.pdf');
    expect(renamed.path, renamedPath);
    expect(await File(oldPath).exists(), isFalse);
    expect(await File(renamedPath).readAsString(), 'pdf');
  });
}
