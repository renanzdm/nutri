import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

class MachineFingerprint {
  const MachineFingerprint._();

  static Future<String> current() async {
    if (Platform.isWindows) {
      try {
        final result = await Process.run(
          'reg',
          [
            'query',
            r'HKLM\SOFTWARE\Microsoft\Cryptography',
            '/v',
            'MachineGuid',
          ],
          runInShell: false,
        );
        final machineGuid = parseWindowsMachineGuid(result.stdout.toString());

        if (result.exitCode == 0 && machineGuid != null) {
          return fromWindowsMachineGuid(machineGuid);
        }
      } on ProcessException {
        // Usa o fallback abaixo quando o Registro não estiver acessível.
      }
    }

    if (Platform.isLinux) {
      for (final path in const [
        '/etc/machine-id',
        '/var/lib/dbus/machine-id',
      ]) {
        try {
          final machineId = (await File(path).readAsString()).trim();
          if (machineId.isNotEmpty) {
            return fromLinuxMachineId(machineId);
          }
        } on FileSystemException {
          // Tenta a próxima localização ou usa o fallback abaixo.
        }
      }
    }

    return fromEnvironment(Platform.environment);
  }

  static String fromWindowsMachineGuid(String machineGuid) {
    return _hash('WINDOWS|${machineGuid.trim().toUpperCase()}');
  }

  static String? parseWindowsMachineGuid(String regOutput) {
    final match = RegExp(
      r'MachineGuid\s+REG_SZ\s+([^\r\n]+)',
      caseSensitive: false,
    ).firstMatch(regOutput);

    final value = match?.group(1)?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  static String fromLinuxMachineId(String machineId) {
    return _hash('LINUX|${machineId.trim().toLowerCase()}');
  }

  static String fromEnvironment(Map<String, String> environment) {
    final parts = [
      environment['COMPUTERNAME'] ?? '',
      environment['PROCESSOR_IDENTIFIER'] ?? '',
      environment['PROCESSOR_ARCHITECTURE'] ?? '',
      environment['USERDOMAIN'] ?? '',
    ].map((value) => value.trim().toUpperCase()).join('|');

    return _hash('FALLBACK|$parts');
  }

  static String _hash(String value) =>
      sha256.convert(utf8.encode(value)).toString();
}
