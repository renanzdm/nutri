import 'dart:convert';

import 'package:cryptography/cryptography.dart';

import 'offline_license.dart';

class LicenseVerifier {
  const LicenseVerifier({
    required this.publicKeyBase64,
    Ed25519? algorithm,
  }) : _algorithm = algorithm;

  final String publicKeyBase64;
  final Ed25519? _algorithm;

  Future<LicenseValidationResult> verify({
    required String token,
    required String currentFingerprint,
    DateTime? now,
    List<String> requiredFeatures = const [],
  }) async {
    try {
      return await _verify(
        token: token,
        currentFingerprint: currentFingerprint,
        now: now,
        requiredFeatures: requiredFeatures,
      );
    } on Object {
      return const LicenseValidationResult.invalid(
        'Licenca corrompida ou chave publica invalida.',
      );
    }
  }

  Future<LicenseValidationResult> _verify({
    required String token,
    required String currentFingerprint,
    required DateTime? now,
    required List<String> requiredFeatures,
  }) async {
    final parts = token.trim().split('.');

    if (parts.length != 2) {
      return const LicenseValidationResult.invalid(
          'Formato de licenca invalido.');
    }

    final payloadBytes = _decodeBase64Url(parts[0]);
    final signatureBytes = _decodeBase64Url(parts[1]);
    final publicKeyBytes = base64Decode(publicKeyBase64);
    final publicKey = SimplePublicKey(
      publicKeyBytes,
      type: KeyPairType.ed25519,
    );
    final algorithm = _algorithm ?? Ed25519();
    final signature = Signature(signatureBytes, publicKey: publicKey);
    final isSigned = await algorithm.verify(payloadBytes, signature: signature);

    if (!isSigned) {
      return const LicenseValidationResult.invalid(
        'Assinatura da licenca invalida.',
      );
    }

    final payload = jsonDecode(utf8.decode(payloadBytes));

    if (payload is! Map<String, dynamic>) {
      return const LicenseValidationResult.invalid(
        'Conteudo da licenca invalido.',
      );
    }

    final license = OfflineLicense.fromJson(payload);

    if (license.machineFingerprint != currentFingerprint) {
      return const LicenseValidationResult.invalid(
        'Licenca emitida para outro computador.',
      );
    }

    if (license.isExpired(now ?? DateTime.now())) {
      return const LicenseValidationResult.invalid('Licenca expirada.');
    }

    for (final feature in requiredFeatures) {
      if (!license.features.contains(feature)) {
        return LicenseValidationResult.invalid(
          'A licenca nao libera o modulo $feature.',
        );
      }
    }

    return LicenseValidationResult.valid(license);
  }

  List<int> _decodeBase64Url(String value) {
    return base64Url.decode(base64Url.normalize(value));
  }
}

class LicenseValidationResult {
  const LicenseValidationResult._({
    required this.isValid,
    this.license,
    this.errorMessage,
  });

  const LicenseValidationResult.valid(OfflineLicense license)
      : this._(isValid: true, license: license);

  const LicenseValidationResult.invalid(String errorMessage)
      : this._(isValid: false, errorMessage: errorMessage);

  final bool isValid;
  final OfflineLicense? license;
  final String? errorMessage;
}
