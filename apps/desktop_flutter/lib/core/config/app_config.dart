class AppConfig {
  const AppConfig({
    required this.environmentName,
    this.licensePublicKey = '',
  });

  const AppConfig.fromEnvironment()
      : environmentName = const String.fromEnvironment(
          'APP_ENV',
          defaultValue: 'development',
        ),
        licensePublicKey = const String.fromEnvironment(
          'LICENSE_PUBLIC_KEY',
          defaultValue: '',
        );

  final String environmentName;
  final String licensePublicKey;
}
