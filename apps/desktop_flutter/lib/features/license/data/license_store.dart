import 'dart:io';

class LicenseStore {
  const LicenseStore({required this.filePath});

  factory LicenseStore.defaultStore() {
    final appData = Platform.environment['APPDATA'];
    final basePath = appData != null && appData.trim().isNotEmpty
        ? appData
        : Directory.current.path;

    return LicenseStore(
      filePath:
          '$basePath${Platform.pathSeparator}Nutribovinos${Platform.pathSeparator}license.nbl',
    );
  }

  final String filePath;

  Future<String?> load() async {
    final file = File(filePath);
    if (!await file.exists()) {
      return null;
    }

    final token = (await file.readAsString()).trim();
    return token.isEmpty ? null : token;
  }

  Future<void> save(String token) async {
    final file = File(filePath);
    await file.parent.create(recursive: true);
    await file.writeAsString(token.trim(), flush: true);
  }
}
