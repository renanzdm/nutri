class OfflineLicense {
  const OfflineLicense({
    required this.customerId,
    required this.customerName,
    required this.machineFingerprint,
    required this.issuedAt,
    this.expiresAt,
    this.features = const [],
  });

  factory OfflineLicense.fromJson(Map<String, dynamic> json) {
    return OfflineLicense(
      customerId: json['customerId'].toString(),
      customerName: json['customerName'].toString(),
      machineFingerprint: json['machineFingerprint'].toString(),
      issuedAt: DateTime.parse(json['issuedAt'].toString()),
      expiresAt: json['expiresAt'] == null
          ? null
          : DateTime.parse(json['expiresAt'].toString()),
      features: (json['features'] as List<dynamic>? ?? const [])
          .map((feature) => feature.toString())
          .toList(growable: false),
    );
  }

  final String customerId;
  final String customerName;
  final String machineFingerprint;
  final DateTime issuedAt;
  final DateTime? expiresAt;
  final List<String> features;

  bool isExpired(DateTime now) {
    final expiresAt = this.expiresAt;

    return expiresAt != null && now.isAfter(expiresAt);
  }
}
