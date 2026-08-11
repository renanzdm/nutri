import 'package:flutter_test/flutter_test.dart';
import 'package:nutribovinos_build_manager/services/windows_build_service.dart';

void main() {
  test('creates a branded Brazilian Portuguese Inno Setup script', () {
    final script = buildInnoInstallerScript(
      releaseDirectory: r'C:\release',
      outputDirectory: r'C:\output',
      outputBaseName: 'Nutribovinos-Setup-1.2.3',
      versionName: '1.2.3',
      buildNumber: '7',
      executableName: 'Nutribovinos.exe',
      installerIconPath: r'C:\project\app_icon.ico',
    );

    expect(script, contains('AppPublisher=Nutribovinos'));
    expect(script, contains('PrivilegesRequired=admin'));
    expect(script, contains('BrazilianPortuguese.isl'));
    expect(script, contains('SetupIconFile="C:\\project\\app_icon.ico"'));
    expect(script, contains('VersionInfoVersion=1.2.3.7'));
    expect(script, contains('Tasks: desktopicon'));
    expect(script, contains('UninstallDisplayIcon={app}\\Nutribovinos.exe'));
  });
}
