import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutribovinos_desktop/features/license/domain/license_verifier.dart';

void main() {
  test('validates a signed license for the current machine', () async {
    final algorithm = Ed25519();
    final keyPair = await algorithm.newKeyPair();
    final publicKey = await keyPair.extractPublicKey();
    final payload = utf8.encode(jsonEncode({
      'customerId': 'cliente-001',
      'customerName': 'Cliente Teste',
      'machineFingerprint': 'machine-abc',
      'issuedAt': '2026-08-08T00:00:00.000',
      'features': ['nutrition'],
    }));
    final signature = await algorithm.sign(payload, keyPair: keyPair);
    final token =
        '${base64UrlEncode(payload)}.${base64UrlEncode(signature.bytes)}';
    final verifier = LicenseVerifier(
      publicKeyBase64: base64Encode(publicKey.bytes),
      algorithm: algorithm,
    );

    final result = await verifier.verify(
      token: token,
      currentFingerprint: 'machine-abc',
      now: DateTime(2026, 8, 8),
    );

    expect(result.isValid, isTrue);
    expect(result.license?.customerId, 'cliente-001');
  });

  test('rejects a license generated for another machine', () async {
    final algorithm = Ed25519();
    final keyPair = await algorithm.newKeyPair();
    final publicKey = await keyPair.extractPublicKey();
    final payload = utf8.encode(jsonEncode({
      'customerId': 'cliente-001',
      'customerName': 'Cliente Teste',
      'machineFingerprint': 'machine-abc',
      'issuedAt': '2026-08-08T00:00:00.000',
    }));
    final signature = await algorithm.sign(payload, keyPair: keyPair);
    final token =
        '${base64UrlEncode(payload)}.${base64UrlEncode(signature.bytes)}';
    final verifier = LicenseVerifier(
      publicKeyBase64: base64Encode(publicKey.bytes),
      algorithm: algorithm,
    );

    final result = await verifier.verify(
      token: token,
      currentFingerprint: 'other-machine',
      now: DateTime(2026, 8, 8),
    );

    expect(result.isValid, isFalse);
    expect(result.errorMessage, 'Licença emitida para outro computador.');
  });

  test('rejects a malformed license without throwing', () async {
    const verifier = LicenseVerifier(publicKeyBase64: 'invalid');

    final result = await verifier.verify(
      token: 'not-a-license',
      currentFingerprint: 'machine-abc',
    );

    expect(result.isValid, isFalse);
  });
}
