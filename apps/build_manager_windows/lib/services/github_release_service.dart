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
    final sourceRepository = _repositorySlug(request.repositoryUrl);
    final repository = _repositorySlug(request.releaseRepositoryUrl);
    final tag = 'v${request.versionName.trim()}';
    final assetName = File(build.artifactPath).uri.pathSegments.last;
    final sha256 = await _sha256(build.artifactPath);
    final temporaryDirectory = await Directory.systemTemp.createTemp(
      'nutribovinos-release-',
    );
    final manifestFile = File(
      '${temporaryDirectory.path}${Platform.pathSeparator}latest.json',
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
        manifestFile.path,
      ]);
      if (sourceRepository != repository) {
        final sourceReleaseExists = await _runGh([
          'release',
          'view',
          tag,
          '--repo',
          sourceRepository,
        ], throwOnError: false);
        if (!sourceReleaseExists) {
          await _runGh([
            'release',
            'create',
            tag,
            '--repo',
            sourceRepository,
            '--title',
            'Boi 888 $tag',
            '--notes',
            'Atualizacao para o novo servidor de releases',
            '--latest',
          ]);
        }
        await _runGh([
          'release',
          'upload',
          tag,
          manifestFile.path,
          '--repo',
          sourceRepository,
          '--clobber',
        ]);
      }
      _log(
          'Release publicada: https://github.com/$repository/releases/tag/$tag');
    } finally {
      if (await manifestFile.exists()) await manifestFile.delete();
      if (await temporaryDirectory.exists()) {
        await temporaryDirectory.delete();
      }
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

  Future<bool> _runGh(
    List<String> arguments, {
    bool throwOnError = true,
  }) async {
    final executable = await _findGhExecutable();
    _log('> $executable ${arguments.join(' ')}');
    final result = await Process.run(executable, arguments);
    if (result.stdout.toString().trim().isNotEmpty) {
      _log(result.stdout.toString().trim());
    }
    if (result.exitCode != 0 && throwOnError) {
      throw ProcessException(
          'gh', arguments, result.stderr.toString(), result.exitCode);
    }
    return result.exitCode == 0;
  }

  Future<String> _findGhExecutable() async {
    final candidates = <String>[
      r'C:\Program Files\GitHub CLI\gh.exe',
      r'C:\Program Files (x86)\GitHub CLI\gh.exe',
    ];
    final localAppData = Platform.environment['LOCALAPPDATA'];
    if (localAppData != null && localAppData.trim().isNotEmpty) {
      candidates.add(
        '$localAppData${Platform.pathSeparator}Programs${Platform.pathSeparator}GitHub CLI${Platform.pathSeparator}gh.exe',
      );
    }
    for (final candidate in candidates) {
      if (await File(candidate).exists()) return candidate;
    }

    try {
      final result = await Process.run('where.exe', ['gh.exe']);
      if (result.exitCode == 0) {
        final path = result.stdout
            .toString()
            .split(RegExp(r'[\r\n]+'))
            .map((line) => line.trim())
            .firstWhere((line) => line.isNotEmpty, orElse: () => '');
        if (path.isNotEmpty && await File(path).exists()) return path;
      }
    } on ProcessException {
      // A mensagem abaixo orienta a instalação/reabertura do gerenciador.
    }

    throw StateError(
      'GitHub CLI nao encontrado. Feche e abra novamente o build_manager '
      'apos instalar o gh, ou verifique se gh.exe existe em '
      'C:\\Program Files\\GitHub CLI.',
    );
  }

  void _log(String message) => onLog?.call(message);
}
