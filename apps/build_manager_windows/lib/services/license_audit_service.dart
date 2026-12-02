import 'dart:convert';
import 'dart:io';

class LicenseAuditService {
  static const _endpoint =
      'https://script.google.com/macros/s/AKfycbwNwh9sRFQEzV-2C9pxHdFS9ckQfia1qJTHuJmN1iLOOpwBxCcY5qYtyvkabJuPzr67Sw/exec';
  static const _secret = 'NUTRIBOVINOS-SEGREDO-2026';

  Future<void> record({
    required String customerId,
    required String customerName,
    required String machineFingerprint,
    required DateTime issuedAt,
    DateTime? expiresAt,
    required String version,
  }) async {
    final client = HttpClient();
    try {
      final payload = utf8.encode(jsonEncode({
        'secret': _secret,
        'customerId': customerId,
        'customerName': customerName,
        'machineFingerprint': machineFingerprint,
        'issuedAt': issuedAt.toUtc().toIso8601String(),
        'expiresAt': expiresAt?.toUtc().toIso8601String() ?? '',
        'version': version,
        'status': 'emitida',
      }));
      var response = await _post(client, Uri.parse(_endpoint), payload);
      final isRedirect =
          const [301, 302, 303, 307, 308].contains(response.statusCode);
      if (isRedirect) {
        final location = response.headers.value(HttpHeaders.locationHeader);
        await response.drain<void>();
        if (location == null || location.isEmpty) {
          throw StateError('Registro remoto redirecionou sem destino.');
        }
        final redirectUri = Uri.parse(location).replace(
          queryParameters: {
            ...Uri.parse(location).queryParameters,
            'payload': base64UrlEncode(payload),
          },
        );
        response = await client.getUrl(redirectUri).then((request) {
          request.followRedirects = false;
          return request.close();
        });
      }
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw StateError(
            'Registro remoto retornou HTTP ${response.statusCode}.');
      }
      final decoded = jsonDecode(body);
      if (decoded is! Map || decoded['ok'] != true) {
        throw StateError('Registro remoto recusado.');
      }
    } finally {
      client.close(force: true);
    }
  }

  Future<HttpClientResponse> _post(
    HttpClient client,
    Uri uri,
    List<int> payload,
  ) async {
    final request = await client.postUrl(uri);
    request.followRedirects = false;
    request.headers.contentType = ContentType.json;
    request.contentLength = payload.length;
    request.add(payload);
    return request.close();
  }
}
