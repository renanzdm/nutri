import 'dart:convert';
import 'dart:io';

import '../domain/windows_build_request.dart';

class GitHubReleaseService {
  GitHubReleaseService({this.onLog});

  final void Function(String message)? onLog;

  Future<void> publishWindows({
    required WindowsBuildRequest request,
    required WindowsBuildResult build,
  }) async {
    final repository = _repositorySlug(request.repositoryUrl);
    final tag = 'v${request.versionName.trim()}';
    final assetName = File(build.artifactPath).uri.pathSegments.last;
    final sha256 = await _sha256(build.artifactPath);
    final manifestFile = File(
      '${Directory.systemTemp.path}${Platform.pathSeparator}'
      'nutribovinos-latest-${request.versionName.replaceAll('.', '_')}.json',
    );
    final manifest = {
      'version': request.versionName.trim(),
      'publishedAt': DateTime.now().toUtc().toIso8601String(),
      'notes': request.releaseNotes.trim(),
      'windows': {
        'url':
            'https://github.com/$repository/releases/download/$tag/$assetName',
        'sha256': sha256,
      },
    };
    await manifestFile.writeAsString(
      const JsonEncoder.withIndent('  ').convert(manifest),
      flush: true,
    );
    try {
      _log('Publicando release $tag em $repository...');
      await _runGh([
        'release',
        'create',
        tag,
        '--repo',
        repository,
        '--title',
        'Boi 888 $tag',
        '--notes',
        request.releaseNotes.trim().isEmpty
            ? 'Atualização do Boi 888 $tag.'
            : request.releaseNotes.trim(),
        '--latest',
        build.artifactPath,
        '${manifestFile.path}#latest.json',
      ]);
      _log(
          'Release publicada: https://github.com/$repository/releases/tag/$tag');
    } finally {
      if (await manifestFile.exists()) await manifestFile.delete();
    }
  }

  String _repositorySlug(String repositoryUrl) {
    final uri = Uri.tryParse(repositoryUrl.trim());
    if (uri == null || uri.host.toLowerCase() != 'github.com') {
      throw const FormatException('Informe um repositorio HTTPS do GitHub.');
    }
    final segments =
        uri.pathSegments.where((segment) => segment.isNotEmpty).toList();
    if (segments.length < 2) {
      throw const FormatException('URL do repositorio GitHub incompleta.');
    }
    final repository = segments[1].replaceFirst(RegExp(r'\.git$'), '');
    return '${segments[0]}/$repository';
  }

  Future<String> _sha256(String path) async {
    final result = await Process.run('certutil.exe', [
      '-hashfile',
      path,
      'SHA256',
    ]);
    if (result.exitCode != 0) {
      throw ProcessException(
          'certutil.exe', [], result.stderr.toString(), result.exitCode);
    }
    final hash = RegExp(r'\b[a-fA-F0-9]{64}\b')
        .firstMatch(result.stdout.toString())
        ?.group(0)
        ?.toLowerCase();
    if (hash == null) {
      throw const FormatException('SHA-256 nao encontrado.');
    }
    return hash;
  }

  Future<void> _runGh(List<String> arguments) async {
    _log('> gh ${arguments.join(' ')}');
    final result = await Process.run('gh', arguments, runInShell: true);
    if (result.stdout.toString().trim().isNotEmpty) {
      _log(result.stdout.toString().trim());
    }
    if (result.exitCode != 0) {
      throw ProcessException(
          'gh', arguments, result.stderr.toString(), result.exitCode);
    }
  }

  void _log(String message) => onLog?.call(message);
}
