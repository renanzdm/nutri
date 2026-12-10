import 'dart:async';
import 'dart:io';

import '../../../core/config/app_config.dart';
import '../data/update_service.dart';

class AutoUpdateCoordinator {
  AutoUpdateCoordinator({required this.config});

  final AppConfig config;
  Timer? _initialTimer;
  Timer? _periodicTimer;
  bool _running = false;

  void start() {
    if (config.environmentName != 'production' ||
        config.updateManifestUrl.trim().isEmpty) {
      return;
    }
    _initialTimer = Timer(const Duration(seconds: 30), () {
      _checkAndInstall();
      _periodicTimer = Timer.periodic(
        const Duration(hours: 6),
        (_) => _checkAndInstall(),
      );
    });
  }

  void dispose() {
    _initialTimer?.cancel();
    _periodicTimer?.cancel();
  }

  Future<void> _checkAndInstall() async {
    if (_running) return;
    _running = true;
    final service = UpdateService(
      currentVersion: config.appVersion,
      manifestUrl: Uri.parse(config.updateManifestUrl),
    );
    try {
      final update = await service.checkForUpdate();
      if (update == null) return;
      final file = await service.downloadAndVerify(update);
      await service.launchDownloadedPackage(file);
      exit(0);
    } catch (_) {
      // A falha no atualizador não pode impedir o aplicativo de iniciar.
    } finally {
      service.dispose();
      _running = false;
    }
  }
}
