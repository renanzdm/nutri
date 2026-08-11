import 'package:flutter_test/flutter_test.dart';
import 'package:nutribovinos_desktop/core/config/app_config.dart';

void main() {
  test('keeps offline desktop configuration', () {
    const config = AppConfig(
      environmentName: 'test',
      licensePublicKey: 'public-key',
    );

    expect(config.environmentName, 'test');
    expect(config.licensePublicKey, 'public-key');
  });
}
