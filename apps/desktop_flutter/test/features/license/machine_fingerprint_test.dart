import 'package:flutter_test/flutter_test.dart';
import 'package:nutribovinos_desktop/features/license/domain/machine_fingerprint.dart';

void main() {
  test('generates stable fingerprints from machine data', () {
    final environment = {
      'COMPUTERNAME': 'CLIENTE-01',
      'PROCESSOR_IDENTIFIER': 'CPU',
      'PROCESSOR_ARCHITECTURE': 'AMD64',
      'USERDOMAIN': 'WORKGROUP',
    };

    final first = MachineFingerprint.fromEnvironment(environment);
    final second = MachineFingerprint.fromEnvironment(environment);

    expect(first, second);
    expect(first.length, 64);
  });

  test('extracts and hashes the Windows MachineGuid', () {
    const output = '''
HKEY_LOCAL_MACHINE\\SOFTWARE\\Microsoft\\Cryptography
    MachineGuid    REG_SZ    12345678-abcd-4321-ffff-0123456789ab
''';

    final machineGuid = MachineFingerprint.parseWindowsMachineGuid(output);
    final first = MachineFingerprint.fromWindowsMachineGuid(machineGuid!);
    final second = MachineFingerprint.fromWindowsMachineGuid(
      '12345678-ABCD-4321-FFFF-0123456789AB',
    );

    expect(first, second);
    expect(first.length, 64);
  });
}
