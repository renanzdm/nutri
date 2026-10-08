import 'dart:convert';
import 'dart:io';

class NutritionLocalStore {
  const NutritionLocalStore({required this.filePath});

  factory NutritionLocalStore.defaultStore() {
    final appData = Platform.environment['APPDATA'];
    final basePath = appData != null && appData.trim().isNotEmpty
        ? appData
        : Directory.current.path;

    return NutritionLocalStore(
      filePath:
          '$basePath${Platform.pathSeparator}Nutribovinos${Platform.pathSeparator}nutrition-profile.json',
    );
  }

  final String filePath;

  Future<Map<String, Object?>> loadProfile() async {
    final file = File(filePath);

    if (!await file.exists()) {
      return {};
    }

    final contents = await file.readAsString();
    // A process interruption can leave the file created but empty. Treat it
    // like a missing profile so startup can recover instead of crashing in
    // jsonDecode with "The document is empty".
    if (contents.trim().isEmpty) {
      return {};
    }

    final decoded = jsonDecode(contents);

    if (decoded is! Map<String, dynamic>) {
      return {};
    }

    return decoded.map((key, value) => MapEntry(key, value));
  }

  Future<void> saveProfile(Map<String, Object?> profile) async {
    final file = File(filePath);
    await file.parent.create(recursive: true);
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(profile),
    );
  }

  Future<Map<String, Object?>> loadParameters() => loadProfile();

  Future<void> saveParameters(Map<String, Object?> parameters) {
    return saveProfile(parameters);
  }
}
