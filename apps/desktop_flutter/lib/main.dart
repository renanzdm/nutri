import 'dart:io';

import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import 'app/nutribovinos_app.dart';
import 'core/config/app_config.dart';
import 'shared/widgets/window_close_guard.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    await windowManager.ensureInitialized();
  }
  const config = AppConfig.fromEnvironment();
  runApp(
    const WindowCloseGuard(
      child: NutribovinosApp(config: config),
    ),
  );
}
