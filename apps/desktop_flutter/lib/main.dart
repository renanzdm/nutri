import 'package:flutter/material.dart';

import 'app/nutribovinos_app.dart';
import 'core/config/app_config.dart';

void main() {
  const config = AppConfig.fromEnvironment();

  runApp(const NutribovinosApp(config: config));
}
