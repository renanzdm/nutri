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
    final versionName = request.versionName.trim();
    final buildNumber = request.buildNumber.trim();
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
        '--build-name=$versionName',
        '--build-number=$buildNumber',
        '--dart-define=APP_ENV=production',
        '--dart-define=APP_VERSION=$versionName',
        '--dart-define=UPDATE_MANIFEST_URL=${_updateManifestUrl(request.releaseRepositoryUrl)}',
        '--dart-define=LICENSE_PUBLIC_KEY=${request.publicKeyBase64}',
      ],
      workingDirectory: projectDirectory,
      runInShell: Platform.isWindows,
    );

    final releaseDirectory = await _findReleaseDirectory(projectDirectory);
    final artifact = await _packageRelease(
      projectDirectory: projectDirectory,
      releaseDirectory: releaseDirectory,
      versionName: versionName,
      buildNumber: buildNumber,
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
    final releaseUri = Uri.tryParse(request.releaseRepositoryUrl.trim());
    if (releaseUri == null ||
        releaseUri.scheme != 'https' ||
        releaseUri.host.toLowerCase() != 'github.com') {
      throw const FormatException(
        'Informe um link HTTPS valido do repositorio publico de Releases.',
      );
    }
    if (request.branch.trim().isEmpty ||
        request.flutterProjectPath.trim().isEmpty ||
        request.versionName.trim().isEmpty ||
        request.buildNumber.trim().isEmpty) {
      throw const FormatException('Preencha todos os dados do build.');
    }
    if (!RegExp(r'^\d+\.\d+\.\d+$').hasMatch(request.versionName.trim())) {
      throw const FormatException('Use a versao no formato 1.0.0.');
    }
    if (!RegExp(r'^\d+$').hasMatch(request.buildNumber.trim())) {
      throw const FormatException(
        'O numero do build deve conter apenas numeros.',
      );
    }
    if (request.publicKeyBase64.trim().isEmpty) {
      throw const FormatException('A chave publica de licenca nao foi criada.');
    }
  }

  String _updateManifestUrl(String repositoryUrl) {
    final uri = Uri.tryParse(repositoryUrl.trim());
    if (uri == null || uri.pathSegments.length < 2) {
      throw const FormatException('Repositorio GitHub invalido.');
    }
    final owner = uri.pathSegments[0];
    final repository = uri.pathSegments[1].replaceFirst(RegExp(r'\.git$'), '');
    return 'https://github.com/$owner/$repository/releases/latest/download/latest.json';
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
      [
        'fetch',
        '--prune',
        'origin',
        '+refs/heads/${request.branch.trim()}:refs/remotes/origin/${request.branch.trim()}',
      ],
      workingDirectory: repositoryDirectory,
    );
    _log(
        'Sincronizando a copia de build com origin/${request.branch.trim()}...');
    await _run(
      'git',
      [
        'checkout',
        '--force',
        '-B',
        request.branch.trim(),
        'origin/${request.branch.trim()}',
      ],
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
    required String projectDirectory,
    required String releaseDirectory,
    required String versionName,
    required String buildNumber,
  }) async {
    await Directory(outputDirectory).create(recursive: true);
    final baseName = 'Boi888-Setup-$versionName';
    final inno = await _findInnoCompiler();

    if (inno != null) {
      _log('Inno Setup encontrado. Gerando instalador...');
      final installerPath = await _createInstaller(
        compilerPath: inno,
        releaseDirectory: releaseDirectory,
        outputBaseName: baseName,
        versionName: versionName,
        buildNumber: buildNumber,
        installerIconPath:
            '$projectDirectory${Platform.pathSeparator}windows${Platform.pathSeparator}runner${Platform.pathSeparator}resources${Platform.pathSeparator}app_icon.ico',
      );
      return _PackagedArtifact(installerPath, true);
    }

    throw StateError(
      'Inno Setup 6 nao encontrado. Instale o Inno Setup 6 para gerar o '
      'instalador profissional do Boi 888.',
    );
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
    required String buildNumber,
    required String installerIconPath,
  }) async {
    final executables = await Directory(releaseDirectory)
        .list()
        .where((entity) => entity is File && entity.path.endsWith('.exe'))
        .cast<File>()
        .toList();
    if (executables.isEmpty) {
      throw StateError('Executavel principal nao encontrado na pasta Release.');
    }
    var executable = executables.first;
    for (final candidate in executables) {
      if (candidate.uri.pathSegments.last.toLowerCase() == 'boi888.exe') {
        executable = candidate;
        break;
      }
    }
    final executableName = executable.uri.pathSegments.last;
    final scriptPath =
        '$baseDirectory${Platform.pathSeparator}installer-$outputBaseName.iss';
    final script = buildInnoInstallerScript(
      releaseDirectory: releaseDirectory,
      outputDirectory: outputDirectory,
      outputBaseName: outputBaseName,
      versionName: versionName,
      buildNumber: buildNumber,
      executableName: executableName,
      installerIconPath:
          await File(installerIconPath).exists() ? installerIconPath : null,
    );
    await File(scriptPath).writeAsString(script, flush: true);
    try {
      await _run(compilerPath, [scriptPath]);
    } finally {
      final scriptFile = File(scriptPath);
      if (await scriptFile.exists()) {
        await scriptFile.delete();
      }
    }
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

  void _log(String message) => onLog?.call(message);
}

String buildInnoInstallerScript({
  required String releaseDirectory,
  required String outputDirectory,
  required String outputBaseName,
  required String versionName,
  required String buildNumber,
  required String executableName,
  String? installerIconPath,
}) {
  final setupIcon =
      installerIconPath == null ? '' : 'SetupIconFile="$installerIconPath"\n';
  return '''
[Setup]
AppId={{7B6F471D-8FC8-4EA7-8E8B-2BB298A8427B}
AppName=Boi 888
AppVerName=Boi 888 $versionName
AppVersion=$versionName
AppPublisher=Boi 888
AppCopyright=Copyright (C) 2026 Boi 888
DefaultDirName={autopf}\\Boi 888
DefaultGroupName=Boi 888
DisableProgramGroupPage=yes
PrivilegesRequired=admin
OutputDir=$outputDirectory
OutputBaseFilename=$outputBaseName
Compression=lzma2
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
WizardStyle=modern
DisableWelcomePage=no
CloseApplications=yes
RestartApplications=no
UsePreviousAppDir=yes
UsePreviousGroup=yes
UninstallDisplayIcon={app}\\$executableName
VersionInfoCompany=Boi 888
VersionInfoDescription=Instalador do Boi 888
VersionInfoProductName=Boi 888
VersionInfoProductVersion=$versionName
VersionInfoVersion=$versionName.$buildNumber
$setupIcon
[Languages]
Name: "brazilianportuguese"; MessagesFile: "compiler:Languages\\BrazilianPortuguese.isl"

[Files]
Source: "$releaseDirectory\\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Tasks]
Name: "desktopicon"; Description: "Criar um atalho na Área de Trabalho"; GroupDescription: "Atalhos adicionais:"; Flags: checkedonce

[Icons]
Name: "{autoprograms}\\Boi 888"; Filename: "{app}\\$executableName"
Name: "{autodesktop}\\Boi 888"; Filename: "{app}\\$executableName"; Tasks: desktopicon

[Run]
Filename: "{app}\\$executableName"; Description: "Abrir Boi 888"; Flags: nowait postinstall skipifsilent
''';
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
