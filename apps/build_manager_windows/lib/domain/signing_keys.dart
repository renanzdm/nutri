import 'dart:convert';

import 'package:cryptography/cryptography.dart';

class SigningKeys {
  const SigningKeys({
    required this.privateKeyBase64,
    required this.publicKeyBase64,
  });

  factory SigningKeys.fromJson(Map<String, dynamic> json) {
    return SigningKeys(
      privateKeyBase64: json['privateKey'].toString(),
      publicKeyBase64: json['publicKey'].toString(),
    );
  }

  final String privateKeyBase64;
  final String publicKeyBase64;

  Map<String, Object?> toJson() => {
        'privateKey': privateKeyBase64,
        'publicKey': publicKeyBase64,
      };

  SimpleKeyPairData toKeyPair() {
    return SimpleKeyPairData(
      base64Decode(privateKeyBase64),
      publicKey: SimplePublicKey(
        base64Decode(publicKeyBase64),
        type: KeyPairType.ed25519,
      ),
      type: KeyPairType.ed25519,
    );
  }
}
