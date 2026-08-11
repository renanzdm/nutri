import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../data/signing_key_store.dart';
import '../domain/windows_build_request.dart';

typedef BuildLog = void Function(String message);

class WindowsBuildService {
  WindowsBuildService({
    String? baseDirectory,
    this.onLog,
  }) : baseDirectory = baseDirectory ?? SigningKeyStore.defaultBaseDirectory();

  final String baseDirectory;
  final BuildLog? onLog;

  String get repositoryDirectory =>
      '$baseDirectory${Platform.pathSeparator}workspace${Platform.pathSeparator}repository';

  String get outputDirectory =>
      '$baseDirectory${Platform.pathSeparator}outputs';

  Future<WindowsBuildResult> build(WindowsBuildRequest request) async {
    _validateRequest(request);
    await Directory(baseDirectory).create(recursive: true);
    await _synchronizeRepository(request);

    final projectDirectory = _resolveInsideRepository(
      request.flutterProjectPath,
    );
    final pubspec = File(
      '$projectDirectory${Platform.pathSeparator}pubspec.yaml',
    );
    if (!await pubspec.exists()) {
      throw StateError(
        'Projeto Flutter nao encontrado em ${request.flutterProjectPath}.',
      );
    }

    final flutterExecutable = await _findFlutterExecutable();
    _log('Flutter encontrado em: $flutterExecutable');

    await _run(
      flutterExecutable,
      ['pub', 'get'],
      workingDirectory: projectDirectory,
      runInShell: Platform.isWindows,
    );
    await _run(
      flutterExecutable,
      [
        'build',
        'windows',
        '--release',
        '--build-name=${request.versionName}',
        '--build-number=${request.buildNumber}',
        '--dart-define=APP_ENV=production',
        '--dart-define=LICENSE_PUBLIC_KEY=${request.publicKeyBase64}',
      ],
      workingDirectory: projectDirectory,
      runInShell: Platform.isWindows,
    );

    final releaseDirectory = await _findReleaseDirectory(projectDirectory);
    final artifact = await _packageRelease(
      releaseDirectory: releaseDirectory,
      versionName: request.versionName,
      buildNumber: request.buildNumber,
    );

    return WindowsBuildResult(
      repositoryDirectory: repositoryDirectory,
      releaseDirectory: releaseDirectory,
      artifactPath: artifact.path,
      isInstaller: artifact.isInstaller,
    );
  }

  void _validateRequest(WindowsBuildRequest request) {
    final uri = Uri.tryParse(request.repositoryUrl.trim());
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.toLowerCase() != 'github.com') {
      throw const FormatException(
        'Informe um link HTTPS valido de repositorio do GitHub.',
      );
    }
    if (request.branch.trim().isEmpty ||
        request.flutterProjectPath.trim().isEmpty ||
        request.versionName.trim().isEmpty ||
        request.buildNumber.trim().isEmpty) {
      throw const FormatException('Preencha todos os dados do build.');
    }
    if (request.publicKeyBase64.trim().isEmpty) {
      throw const FormatException('A chave publica de licenca nao foi criada.');
    }
  }

  Future<void> _synchronizeRepository(WindowsBuildRequest request) async {
    final repository = Directory(repositoryDirectory);
    final gitDirectory = Directory(
      '$repositoryDirectory${Platform.pathSeparator}.git',
    );

    if (!await gitDirectory.exists()) {
      await repository.parent.create(recursive: true);
      _log('Baixando o repositorio do GitHub...');
      await _run(
        'git',
        [
          'clone',
          '--branch',
          request.branch.trim(),
          '--single-branch',
          request.repositoryUrl.trim(),
          repositoryDirectory,
        ],
      );
      return;
    }

    _log('Atualizando o repositorio local...');
    await _run(
      'git',
      ['remote', 'set-url', 'origin', request.repositoryUrl.trim()],
      workingDirectory: repositoryDirectory,
    );
    await _run(
      'git',
      ['fetch', 'origin', request.branch.trim()],
      workingDirectory: repositoryDirectory,
    );
    final checkout = await _run(
      'git',
      ['checkout', request.branch.trim()],
      workingDirectory: repositoryDirectory,
      throwOnError: false,
    );
    if (checkout != 0) {
      await _run(
        'git',
        [
          'checkout',
          '-b',
          request.branch.trim(),
          'origin/${request.branch.trim()}'
        ],
        workingDirectory: repositoryDirectory,
      );
    }
    await _run(
      'git',
      ['pull', '--ff-only', 'origin', request.branch.trim()],
      workingDirectory: repositoryDirectory,
    );
  }

  String _resolveInsideRepository(String relativePath) {
    final normalized = relativePath
        .trim()
        .replaceAll('/', Platform.pathSeparator)
        .replaceAll('\\', Platform.pathSeparator);
    if (normalized.contains('..') || PathTools.isAbsolute(normalized)) {
      throw const FormatException('Caminho do projeto Flutter invalido.');
    }
    return '$repositoryDirectory${Platform.pathSeparator}$normalized';
  }

  Future<String> _findFlutterExecutable() async {
    final candidates = <String>[];
    final flutterRoot = _environmentValue('FLUTTER_ROOT');
    final userProfile = _environmentValue('USERPROFILE');

    if (flutterRoot != null) {
      candidates.add(
        '$flutterRoot${Platform.pathSeparator}bin${Platform.pathSeparator}flutter.bat',
      );
    }
    if (userProfile != null) {
      candidates.addAll([
        '$userProfile${Platform.pathSeparator}.puro${Platform.pathSeparator}envs${Platform.pathSeparator}default${Platform.pathSeparator}flutter${Platform.pathSeparator}bin${Platform.pathSeparator}flutter.bat',
        '$userProfile${Platform.pathSeparator}.puro${Platform.pathSeparator}bin${Platform.pathSeparator}flutter.bat',
        '$userProfile${Platform.pathSeparator}flutter${Platform.pathSeparator}bin${Platform.pathSeparator}flutter.bat',
      ]);
    }

    final path = _environmentValue('PATH');
    if (path != null) {
      for (final directory in path.split(Platform.isWindows ? ';' : ':')) {
        final cleanDirectory = directory.trim().replaceAll('"', '');
        if (cleanDirectory.isNotEmpty) {
          candidates.add(
            '$cleanDirectory${Platform.pathSeparator}${Platform.isWindows ? 'flutter.bat' : 'flutter'}',
          );
        }
      }
    }

    final visited = <String>{};
    for (final candidate in candidates) {
      if (visited.add(candidate.toLowerCase()) &&
          await File(candidate).exists()) {
        return candidate;
      }
    }

    if (Platform.isWindows) {
      try {
        final result = await Process.run(
          'where.exe',
          ['flutter.bat'],
          runInShell: false,
        );
        if (result.exitCode == 0) {
          for (final line
              in result.stdout.toString().split(RegExp(r'[\r\n]+'))) {
            final candidate = line.trim();
            if (candidate.isNotEmpty && await File(candidate).exists()) {
              return candidate;
            }
          }
        }
      } on ProcessException {
        // A mensagem abaixo orienta a configuracao quando o PATH nao existe.
      }
    }

    throw StateError(
      'Flutter SDK nao encontrado. Instale/configure o Flutter no PATH ou '
      'defina a variavel FLUTTER_ROOT e abra novamente o gerenciador.',
    );
  }

  String? _environmentValue(String name) {
    for (final entry in Platform.environment.entries) {
      if (entry.key.toUpperCase() == name.toUpperCase()) {
        final value = entry.value.trim();
        return value.isEmpty ? null : value;
      }
    }
    return null;
  }

  Future<String> _findReleaseDirectory(String projectDirectory) async {
    final candidates = [
      '$projectDirectory${Platform.pathSeparator}build${Platform.pathSeparator}windows${Platform.pathSeparator}x64${Platform.pathSeparator}runner${Platform.pathSeparator}Release',
      '$projectDirectory${Platform.pathSeparator}build${Platform.pathSeparator}windows${Platform.pathSeparator}runner${Platform.pathSeparator}Release',
    ];
    for (final candidate in candidates) {
      if (await Directory(candidate).exists()) {
        return candidate;
      }
    }
    throw StateError('Pasta Release do Windows nao encontrada apos o build.');
  }

  Future<_PackagedArtifact> _packageRelease({
    required String releaseDirectory,
    required String versionName,
    required String buildNumber,
  }) async {
    await Directory(outputDirectory).create(recursive: true);
    final stamp = DateTime.now()
        .toUtc()
        .toIso8601String()
        .replaceAll(RegExp(r'[^0-9]'), '')
        .substring(0, 14);
    final baseName = 'Nutribovinos-Windows-$versionName-$buildNumber-$stamp';
    final inno = await _findInnoCompiler();

    if (inno != null) {
      _log('Inno Setup encontrado. Gerando instalador...');
      final installerPath = await _createInstaller(
        compilerPath: inno,
        releaseDirectory: releaseDirectory,
        outputBaseName: baseName,
        versionName: versionName,
      );
      return _PackagedArtifact(installerPath, true);
    }

    _log('Inno Setup nao encontrado. Gerando pacote ZIP completo...');
    final zipPath = '$outputDirectory${Platform.pathSeparator}$baseName.zip';
    await _run(
      'powershell',
      [
        '-NoProfile',
        '-Command',
        'Compress-Archive -LiteralPath ${_psQuote(releaseDirectory)} -DestinationPath ${_psQuote(zipPath)}',
      ],
    );
    return _PackagedArtifact(zipPath, false);
  }

  Future<String?> _findInnoCompiler() async {
    final candidates = [
      r'C:\Program Files (x86)\Inno Setup 6\ISCC.exe',
      r'C:\Program Files\Inno Setup 6\ISCC.exe',
    ];
    for (final path in candidates) {
      if (await File(path).exists()) {
        return path;
      }
    }
    return null;
  }

  Future<String> _createInstaller({
    required String compilerPath,
    required String releaseDirectory,
    required String outputBaseName,
    required String versionName,
  }) async {
    final executables = await Directory(releaseDirectory)
        .list()
        .where((entity) => entity is File && entity.path.endsWith('.exe'))
        .cast<File>()
        .toList();
    if (executables.isEmpty) {
      throw StateError('Executavel principal nao encontrado na pasta Release.');
    }
    final executableName = executables.first.uri.pathSegments.last;
    final scriptPath =
        '$baseDirectory${Platform.pathSeparator}installer-$outputBaseName.iss';
    final script = '''
[Setup]
AppId={{7B6F471D-8FC8-4EA7-8E8B-2BB298A8427B}
AppName=Nutribovinos
AppVersion=$versionName
DefaultDirName={autopf}\\Nutribovinos
DefaultGroupName=Nutribovinos
OutputDir=$outputDirectory
OutputBaseFilename=$outputBaseName
Compression=lzma2
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
WizardStyle=modern

[Files]
Source: "$releaseDirectory\\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\\Nutribovinos"; Filename: "{app}\\$executableName"
Name: "{autodesktop}\\Nutribovinos"; Filename: "{app}\\$executableName"

[Run]
Filename: "{app}\\$executableName"; Description: "Abrir Nutribovinos"; Flags: nowait postinstall skipifsilent
''';
    await File(scriptPath).writeAsString(script, flush: true);
    await _run(compilerPath, [scriptPath]);
    return '$outputDirectory${Platform.pathSeparator}$outputBaseName.exe';
  }

  Future<int> _run(
    String executable,
    List<String> arguments, {
    String? workingDirectory,
    bool throwOnError = true,
    bool runInShell = false,
  }) async {
    _log('> $executable ${arguments.join(' ')}');
    final process = await Process.start(
      executable,
      arguments,
      workingDirectory: workingDirectory,
      runInShell: runInShell,
    );
    final stdoutDone = process.stdout
        .transform(const SystemEncoding().decoder)
        .transform(const LineSplitter())
        .listen(_log)
        .asFuture<void>();
    final stderrDone = process.stderr
        .transform(const SystemEncoding().decoder)
        .transform(const LineSplitter())
        .listen(_log)
        .asFuture<void>();
    final exitCode = await process.exitCode;
    await Future.wait([stdoutDone, stderrDone]);
    if (exitCode != 0 && throwOnError) {
      throw ProcessException(
        executable,
        arguments,
        'Comando finalizado com codigo $exitCode.',
        exitCode,
      );
    }
    return exitCode;
  }

  String _psQuote(String value) => "'${value.replaceAll("'", "''")}'";

  void _log(String message) => onLog?.call(message);
}

class _PackagedArtifact {
  const _PackagedArtifact(this.path, this.isInstaller);

  final String path;
  final bool isInstaller;
}

class PathTools {
  const PathTools._();

  static bool isAbsolute(String path) {
    return RegExp(r'^[A-Za-z]:[\\/]').hasMatch(path) ||
        path.startsWith('\\\\') ||
        path.startsWith('/');
  }
}
