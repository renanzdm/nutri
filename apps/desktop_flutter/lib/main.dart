import 'dart:io';

import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import 'app/nutribovinos_app.dart';
import 'core/config/app_config.dart';
import 'features/update/services/auto_update_coordinator.dart';
import 'shared/widgets/window_close_guard.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    await windowManager.ensureInitialized();
  }
  const config = AppConfig.fromEnvironment();
  final autoUpdate = AutoUpdateCoordinator(config: config)..start();

  runApp(
    const WindowCloseGuard(
      child: NutribovinosApp(config: config),
    ),
  );

  // O processo do aplicativo controla o ciclo de vida do coordenador.
  // Em produção ele permanece ativo para verificar novas versões periodicamente.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    WidgetsBinding.instance.addObserver(_UpdateLifecycleObserver(autoUpdate));
  });
}

class _UpdateLifecycleObserver extends WidgetsBindingObserver {
  _UpdateLifecycleObserver(this.coordinator);

  final AutoUpdateCoordinator coordinator;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached) coordinator.dispose();
  }
}
