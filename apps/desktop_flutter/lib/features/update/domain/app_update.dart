class AppUpdate {
  const AppUpdate({
    required this.version,
    required this.downloadUrl,
    required this.sha256,
    this.notes = '',
    this.publishedAt,
  });

  final String version;
  final Uri downloadUrl;
  final String sha256;
  final String notes;
  final DateTime? publishedAt;
}
