import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutribovinos_build_manager/domain/license_issuer.dart';
import 'package:nutribovinos_build_manager/domain/signing_keys.dart';

void main() {
  test('issues a verifiable Ed25519 license for one fingerprint', () async {
    final algorithm = Ed25519();
    final keyPair = await algorithm.newKeyPair();
    final privateKey = await keyPair.extractPrivateKeyBytes();
    final publicKey = await keyPair.extractPublicKey();
    final keys = SigningKeys(
      privateKeyBase64: base64Encode(privateKey),
      publicKeyBase64: base64Encode(publicKey.bytes),
    );

    final token = await const LicenseIssuer().issue(
      request: LicenseIssueRequest(
        customerId: 'cliente-001',
        customerName: 'Cliente Teste',
        machineFingerprint: 'a' * 64,
        issuedAt: DateTime.utc(2026, 8, 10),
      ),
      keys: keys,
    );
    final parts = token.split('.');
    final payload = base64Url.decode(base64Url.normalize(parts[0]));
    final signature = base64Url.decode(base64Url.normalize(parts[1]));
    final valid = await algorithm.verify(
      payload,
      signature: Signature(signature, publicKey: publicKey),
    );
    final decoded = jsonDecode(utf8.decode(payload)) as Map<String, dynamic>;

    expect(valid, isTrue);
    expect(decoded['machineFingerprint'], 'a' * 64);
    expect(decoded['features'], contains('nutrition'));
  });
}
