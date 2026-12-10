import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../domain/app_update.dart';

class UpdateService {
  UpdateService({
    required this.currentVersion,
    required this.manifestUrl,
    HttpClient? httpClient,
    this.onDownloadProgress,
  }) : _httpClient = httpClient ?? HttpClient();

  final String currentVersion;
  final Uri manifestUrl;
  final void Function(double? progress)? onDownloadProgress;
  final HttpClient _httpClient;

  Future<AppUpdate?> checkForUpdate() async {
    _validateHttps(manifestUrl);
    final request = await _httpClient.getUrl(manifestUrl);
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    final response = await request.close();
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException(
        'Servidor de atualizações respondeu com HTTP ${response.statusCode}.',
        uri: manifestUrl,
      );
    }

    final payload = jsonDecode(await response.transform(utf8.decoder).join());
    if (payload is! Map<String, dynamic>) {
      throw const FormatException('Manifesto de atualização inválido.');
    }

    final version = _requiredString(payload, 'version');
    if (_compareVersions(version, currentVersion) <= 0) return null;

    final platformPayload = payload[Platform.isWindows ? 'windows' : 'linux'];
    if (platformPayload is! Map<String, dynamic>) {
      throw const FormatException(
        'O manifesto não possui pacote para esta plataforma.',
      );
    }
    final downloadUrl = Uri.tryParse(_requiredString(platformPayload, 'url'));
    if (downloadUrl == null) {
      throw const FormatException('URL do pacote de atualização inválida.');
    }
    _validateHttps(downloadUrl);

    final packageFormat = _packageFormat(
      platformPayload['format'],
      downloadUrl,
    );

    final sha256 = _requiredString(platformPayload, 'sha256').toLowerCase();
    if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(sha256)) {
      throw const FormatException('SHA-256 do pacote de atualização inválido.');
    }

    return AppUpdate(
      version: version,
      downloadUrl: downloadUrl,
      sha256: sha256,
      packageFormat: packageFormat,
      notes: payload['notes'] as String? ?? '',
      publishedAt: DateTime.tryParse(payload['publishedAt'] as String? ?? ''),
    );
  }

  Future<File> downloadAndVerify(AppUpdate update) async {
    _validateHttps(update.downloadUrl);
    final request = await _httpClient.getUrl(update.downloadUrl);
    final response = await request.close();
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException(
        'Download da atualização falhou com HTTP ${response.statusCode}.',
        uri: update.downloadUrl,
      );
    }

    final remoteName = update.downloadUrl.pathSegments.isEmpty
        ? 'package'
        : update.downloadUrl.pathSegments.last;
    final extension = remoteName.contains('.')
        ? '.${remoteName.split('.').last.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '')}'
        : '';
    final directory = await _downloadsDirectory();
    final file = File(
      '${directory.path}${Platform.pathSeparator}'
      'nutribovinos-update-${update.version.replaceAll('.', '_')}$extension',
    );
    final sink = file.openWrite();
    var received = 0;
    final total = response.contentLength;
    onDownloadProgress?.call(total > 0 ? 0 : null);
    try {
      await for (final chunk in response) {
        received += chunk.length;
        sink.add(chunk);
        onDownloadProgress?.call(
          total > 0 ? (received / total).clamp(0.0, 1.0) : null,
        );
      }
    } finally {
      await sink.close();
    }
    final digest = await sha256.bind(file.openRead()).first;
    if (digest.toString().toLowerCase() != update.sha256) {
      await file.delete();
      throw const FormatException(
        'A atualização foi baixada, mas a assinatura SHA-256 não confere.',
      );
    }
    onDownloadProgress?.call(1);
    return file;
  }

  Future<void> launchDownloadedPackage(
    File file, {
    required String packageFormat,
  }) async {
    if (!await file.exists()) {
      throw StateError('Pacote de atualização não encontrado: ${file.path}.');
    }
    if (Platform.isWindows) {
      await Process.start(file.path, [], mode: ProcessStartMode.detached);
      return;
    }
    if (packageFormat == 'deb') {
      try {
        await Process.start(
          'pkexec',
          ['apt', 'install', '-y', file.path],
          mode: ProcessStartMode.detached,
        );
      } on ProcessException {
        // Algumas distribuições não possuem pkexec; nesse caso, abre o
        // instalador gráfico padrão do sistema.
        await Process.start(
          'xdg-open',
          [file.path],
          mode: ProcessStartMode.detached,
        );
      }
      return;
    }
    await Process.run('chmod', ['+x', file.path]);
    await Process.start(file.path, [], mode: ProcessStartMode.detached);
  }

  Future<Directory> _downloadsDirectory() async {
    final home = Platform.isWindows
        ? Platform.environment['USERPROFILE']
        : Platform.environment['HOME'];
    if (home != null && home.trim().isNotEmpty) {
      final downloads = Directory(
        '$home${Platform.pathSeparator}Downloads',
      );
      await downloads.create(recursive: true);
      return downloads;
    }
    return Directory.systemTemp;
  }

  void dispose() => _httpClient.close(force: true);

  static String _requiredString(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is! String || value.trim().isEmpty) {
      throw FormatException('Campo obrigatório ausente no manifesto: $key.');
    }
    return value.trim();
  }

  static void _validateHttps(Uri uri) {
    if (uri.scheme != 'https' || uri.host.isEmpty) {
      throw const FormatException(
        'As atualizações precisam ser servidas por uma URL HTTPS.',
      );
    }
  }

  static String _packageFormat(Object? declaredFormat, Uri url) {
    final format =
        declaredFormat is String ? declaredFormat.trim().toLowerCase() : null;
    if (format == 'deb' || format == 'appimage' || format == 'exe') {
      return format!;
    }
    final fileName =
        url.pathSegments.isEmpty ? '' : url.pathSegments.last.toLowerCase();
    if (fileName.endsWith('.deb')) return 'deb';
    if (fileName.endsWith('.exe')) return 'exe';
    return 'appimage';
  }

  static int _compareVersions(String left, String right) {
    final leftParts = _versionParts(left);
    final rightParts = _versionParts(right);
    for (var index = 0; index < 3; index++) {
      final comparison = leftParts[index].compareTo(rightParts[index]);
      if (comparison != 0) return comparison;
    }
    return 0;
  }

  static List<int> _versionParts(String version) {
    final match = RegExp(r'^(\d+)\.(\d+)\.(\d+)').firstMatch(version.trim());
    if (match == null) {
      throw FormatException('Versão inválida: $version.');
    }
    return [
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    ];
  }
}
