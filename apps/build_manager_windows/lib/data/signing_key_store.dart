import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';

import '../domain/signing_keys.dart';

class SigningKeyStore {
  SigningKeyStore({String? baseDirectory})
      : baseDirectory = baseDirectory ?? defaultBaseDirectory();

  final String baseDirectory;

  String get keyFilePath =>
      '$baseDirectory${Platform.pathSeparator}signing-keys.json';

  static String defaultBaseDirectory() {
    final localAppData = Platform.environment['LOCALAPPDATA'];
    final root = localAppData != null && localAppData.trim().isNotEmpty
        ? localAppData
        : Directory.current.path;
    return '$root${Platform.pathSeparator}NutribovinosBuildManager';
  }

  Future<SigningKeys?> load() async {
    final file = File(keyFilePath);
    if (!await file.exists()) {
      return null;
    }

    final decoded = jsonDecode(await file.readAsString());
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Arquivo de chaves invalido.');
    }
    return SigningKeys.fromJson(decoded);
  }

  Future<SigningKeys> loadOrCreate() async {
    final existing = await load();
    if (existing != null) {
      return existing;
    }

    final algorithm = Ed25519();
    final keyPair = await algorithm.newKeyPair();
    final privateKey = await keyPair.extractPrivateKeyBytes();
    final publicKey = await keyPair.extractPublicKey();
    final keys = SigningKeys(
      privateKeyBase64: base64Encode(privateKey),
      publicKeyBase64: base64Encode(publicKey.bytes),
    );

    final file = File(keyFilePath);
    await file.parent.create(recursive: true);
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(keys.toJson()),
      flush: true,
    );
    return keys;
  }
}
