import 'dart:convert';

import 'package:cryptography/cryptography.dart';

import 'signing_keys.dart';

class LicenseIssueRequest {
  const LicenseIssueRequest({
    required this.customerId,
    required this.customerName,
    required this.machineFingerprint,
    required this.issuedAt,
    this.expiresAt,
  });

  final String customerId;
  final String customerName;
  final String machineFingerprint;
  final DateTime issuedAt;
  final DateTime? expiresAt;
}

class LicenseIssuer {
  const LicenseIssuer();

  Future<String> issue({
    required LicenseIssueRequest request,
    required SigningKeys keys,
  }) async {
    final payload = <String, Object?>{
      'customerId': request.customerId.trim(),
      'customerName': request.customerName.trim(),
      'machineFingerprint': request.machineFingerprint.trim().toLowerCase(),
      'platform': 'windows',
      'issuedAt': request.issuedAt.toUtc().toIso8601String(),
      'expiresAt': request.expiresAt?.toUtc().toIso8601String(),
      'features': const ['nutrition'],
    };
    final payloadBytes = utf8.encode(jsonEncode(payload));
    final signature = await Ed25519().sign(
      payloadBytes,
      keyPair: keys.toKeyPair(),
    );

    return '${base64UrlEncode(payloadBytes)}.${base64UrlEncode(signature.bytes)}';
  }
}
