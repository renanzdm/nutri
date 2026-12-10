class AppConfig {
  const AppConfig({
    required this.environmentName,
    this.licensePublicKey = '',
    this.appVersion = '1.0.0',
    this.updateManifestUrl = '',
  });

  const AppConfig.fromEnvironment()
      : environmentName = const String.fromEnvironment(
          'APP_ENV',
          defaultValue: 'development',
        ),
        licensePublicKey = const String.fromEnvironment(
          'LICENSE_PUBLIC_KEY',
          defaultValue: '',
        ),
        appVersion = const String.fromEnvironment(
          'APP_VERSION',
          defaultValue: '1.0.0',
        ),
        updateManifestUrl = const String.fromEnvironment(
          'UPDATE_MANIFEST_URL',
          defaultValue: '',
        );

  final String environmentName;
  final String licensePublicKey;
  final String appVersion;
  final String updateManifestUrl;
}
