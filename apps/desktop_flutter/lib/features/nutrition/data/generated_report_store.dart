import 'dart:convert';
import 'dart:io';

class GeneratedReport {
  const GeneratedReport({
    required this.id,
    required this.fileName,
    required this.path,
    required this.generatedAt,
  });

  final String id;
  final String fileName;
  final String path;
  final DateTime generatedAt;

  factory GeneratedReport.fromJson(Map<String, dynamic> json) =>
      GeneratedReport(
        id: json['id'] as String,
        fileName: json['fileName'] as String,
        path: json['path'] as String,
        generatedAt: DateTime.parse(json['generatedAt'] as String).toLocal(),
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'fileName': fileName,
        'path': path,
        'generatedAt': generatedAt.toUtc().toIso8601String(),
      };
}

class GeneratedReportStore {
  const GeneratedReportStore({required this.filePath});

  factory GeneratedReportStore.defaultStore() {
    final appData = Platform.environment['APPDATA'];
    final basePath = appData != null && appData.trim().isNotEmpty
        ? appData
        : Directory.current.path;
    return GeneratedReportStore(
      filePath:
          '$basePath${Platform.pathSeparator}Nutribovinos${Platform.pathSeparator}generated-reports.json',
    );
  }

  final String filePath;

  Future<List<GeneratedReport>> list() async {
    final file = File(filePath);
    if (!await file.exists()) return const [];
    final contents = await file.readAsString();
    // A process interruption can leave the file created but empty. Treat it
    // like a missing report index so the reports page can still open.
    if (contents.trim().isEmpty) return const [];

    final decoded = jsonDecode(contents);
    if (decoded is! List) return const [];
    return decoded.whereType<Map>().map((item) {
      return GeneratedReport.fromJson(Map<String, dynamic>.from(item));
    }).toList(growable: false);
  }

  Future<void> add({required String fileName, required String path}) async {
    final reports = (await list()).toList();
    final now = DateTime.now();
    reports.insert(
        0,
        GeneratedReport(
          id: '${now.microsecondsSinceEpoch}',
          fileName: fileName,
          path: path,
          generatedAt: now,
        ));
    final file = File(filePath);
    await file.parent.create(recursive: true);
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(
      reports.map((report) => report.toJson()).toList(growable: false),
    ));
  }

  Future<void> remove(String id) async {
    final reports = await list();
    final remaining = reports.where((report) => report.id != id).toList();
    if (remaining.length == reports.length) return;

    final file = File(filePath);
    await file.parent.create(recursive: true);
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(
      remaining.map((report) => report.toJson()).toList(growable: false),
    ));
  }
}
