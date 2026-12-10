import 'dart:async';
import 'dart:io';

import '../../../core/config/app_config.dart';
import '../data/update_service.dart';
import '../domain/app_update.dart';

typedef UpdateInstallConfirmation = Future<bool> Function(
  AppUpdate update,
  File package,
);

class AutoUpdateCoordinator {
  AutoUpdateCoordinator({
    required this.config,
    required this.onInstallConfirmation,
    required this.onBeforeUpdate,
    this.onDownloadProgress,
  });

  final AppConfig config;
  final UpdateInstallConfirmation onInstallConfirmation;
  final Future<bool> Function() onBeforeUpdate;
  final void Function(double? progress)? onDownloadProgress;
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
      onDownloadProgress: onDownloadProgress,
    );
    try {
      final update = await service.checkForUpdate();
      if (update == null) return;
      if (!await onBeforeUpdate()) return;
      final file = await service.downloadAndVerify(update);
      if (!await onInstallConfirmation(update, file)) return;
      await service.launchDownloadedPackage(
        file,
        packageFormat: update.packageFormat,
      );
      exit(0);
    } catch (_) {
      // A falha no atualizador não pode impedir o aplicativo de iniciar.
    } finally {
      onDownloadProgress?.call(null);
      service.dispose();
      _running = false;
    }
  }
}
