import 'package:flutter_test/flutter_test.dart';
import 'package:nutribovinos_build_manager/services/windows_build_service.dart';

void main() {
  test('creates a branded Brazilian Portuguese Inno Setup script', () {
    final script = buildInnoInstallerScript(
      releaseDirectory: r'C:\release',
      outputDirectory: r'C:\output',
      outputBaseName: 'Boi888-Setup-1.2.3',
      versionName: '1.2.3',
      buildNumber: '7',
      executableName: 'Boi888.exe',
      installerIconPath: r'C:\project\app_icon.ico',
    );

    expect(script, contains('AppPublisher=Boi 888'));
    expect(script, contains('PrivilegesRequired=admin'));
    expect(script, contains('BrazilianPortuguese.isl'));
    expect(script, contains('SetupIconFile="C:\\project\\app_icon.ico"'));
    expect(script, contains('VersionInfoVersion=1.2.3.7'));
    expect(script, contains('Tasks: desktopicon'));
    expect(script, contains('UninstallDisplayIcon={app}\\Boi888.exe'));
  });
}
