import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/config/app_config.dart';
import '../features/license/license_gate.dart';
import '../features/nutrition/data/saved_formulation_repository.dart';
import '../features/nutrition/presentation/nutrition_page.dart';
import '../features/nutrition/presentation/reports_page.dart';
import '../features/update/data/update_service.dart';
import '../features/update/domain/app_update.dart';
import '../features/update/services/auto_update_coordinator.dart';
import '../shared/theme/app_theme.dart';
import '../shared/widgets/app_shell.dart';
import '../shared/widgets/window_close_guard.dart';
import 'app_routes.dart';

class NutribovinosApp extends StatefulWidget {
  const NutribovinosApp({
    required this.config,
    this.nutritionRepository,
    super.key,
  });

  final AppConfig config;
  final NutritionRepository? nutritionRepository;

  @override
  State<NutribovinosApp> createState() => _NutribovinosAppState();
}

class _NutribovinosAppState extends State<NutribovinosApp> {
  late final ValueNotifier<double?> _updateDownloadProgress;
  late final AutoUpdateCoordinator _autoUpdate;
  final _nutritionActions = NutritionPageActions();
  final _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    _updateDownloadProgress = ValueNotifier<double?>(null);
    _autoUpdate = AutoUpdateCoordinator(
      config: widget.config,
      onBeforeUpdate: _saveBeforeUpdate,
      onDownloadProgress: (progress) {
        _updateDownloadProgress.value = progress;
      },
      onInstallConfirmation: _confirmInstall,
    )..start();
  }

  @override
  void dispose() {
    _autoUpdate.dispose();
    _updateDownloadProgress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Boi 888',
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: kDebugMode,
      theme: AppTheme.light(),
      initialRoute: AppRoute.nutrition.path,
      routes: {
        AppRoute.nutrition.path: (_) {
          final navigationTab = ValueNotifier<int>(0);
          final resetRequest = ValueNotifier<int>(0);
          final savedFormulationsRequest = ValueNotifier<int>(0);
          final saveFormulationRequest = ValueNotifier<int>(0);
          return WindowCloseGuard(
            child: LicenseGate(
              config: widget.config,
              child: ValueListenableBuilder<int>(
                valueListenable: navigationTab,
                builder: (context, index, _) => AppShell(
                  selectedIndex: index,
                  moduleNavigation: true,
                  onModuleSelected: (selected) =>
                      navigationTab.value = selected,
                  onReset: () => resetRequest.value++,
                  onShowSavedFormulations: () =>
                      savedFormulationsRequest.value++,
                  onSaveFormulation: () => saveFormulationRequest.value++,
                  onCheckForUpdates: () =>
                      _checkForUpdates(context, widget.config),
                  updateDownloadProgress: _updateDownloadProgress,
                  appVersion: widget.config.appVersion,
                  child: index == 5
                      ? const ReportsPage()
                      : NutritionPage(
                          repository: widget.nutritionRepository,
                          navigationTab: navigationTab,
                          resetRequest: resetRequest,
                          savedFormulationsRequest: savedFormulationsRequest,
                          saveFormulationRequest: saveFormulationRequest,
                          actions: _nutritionActions,
                        ),
                ),
              ),
            ),
          );
        },
      },
    );
  }

  Future<bool> _saveBeforeUpdate() async {
    return await _nutritionActions.saveBeforeUpdate?.call() ?? true;
  }

  Future<bool> _confirmInstall(AppUpdate update, File file) async {
    _updateDownloadProgress.value = null;
    final navigatorContext = _navigatorKey.currentState?.overlay?.context;
    if (!mounted || navigatorContext == null) return false;
    final confirmed = await showDialog<bool>(
      context: navigatorContext,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Text('Instalar atualização ${update.version}?'),
        content: Text(
          'A atualização foi baixada. O aplicativo será fechado e o instalador será iniciado agora.\n\nPacote: ${file.path}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Depois'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Fechar e instalar'),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _checkForUpdates(BuildContext context, AppConfig config) async {
    final manifestUrl = Uri.tryParse(config.updateManifestUrl.trim());
    if (manifestUrl == null || config.updateManifestUrl.trim().isEmpty) {
      await _showUpdateMessage(
        context,
        'A verificação de atualizações ainda não foi configurada para esta versão.',
      );
      return;
    }

    final service = UpdateService(
      currentVersion: config.appVersion,
      manifestUrl: manifestUrl,
    );
    try {
      final update = await service.checkForUpdate();
      if (!context.mounted) return;
      if (update == null) {
        await _showUpdateMessage(
            context, 'Você já está usando a versão mais recente.');
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text('Atualização ${update.version} disponível'),
          content: Text(
            update.notes.trim().isEmpty
                ? 'Uma nova versão está disponível no GitHub Releases.'
                : update.notes,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Depois'),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                await _downloadUpdate(context, config, update);
              },
              child: const Text('Baixar atualização'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (context.mounted) {
        await _showUpdateMessage(
          context,
          'Não foi possível verificar atualizações.\n$error',
        );
      }
    } finally {
      _updateDownloadProgress.value = null;
      service.dispose();
    }
  }

  Future<void> _downloadUpdate(
    BuildContext context,
    AppConfig config,
    AppUpdate update,
  ) async {
    if (!await _saveBeforeUpdate()) return;
    final service = UpdateService(
      currentVersion: config.appVersion,
      manifestUrl: Uri.parse(config.updateManifestUrl),
      onDownloadProgress: (progress) {
        _updateDownloadProgress.value = progress;
      },
    );
    try {
      final file = await service.downloadAndVerify(update);
      if (!context.mounted) return;
      if (await _confirmInstall(update, file)) {
        await service.launchDownloadedPackage(
          file,
          packageFormat: update.packageFormat,
        );
        exit(0);
      }
    } catch (error) {
      if (context.mounted) {
        await _showUpdateMessage(
            context, 'Falha ao baixar a atualização.\n$error');
      }
    } finally {
      service.dispose();
    }
  }

  Future<void> _showUpdateMessage(BuildContext context, String message) {
    return showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Atualizações'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }
}
