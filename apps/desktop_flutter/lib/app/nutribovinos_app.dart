import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/config/app_config.dart';
import '../features/license/license_gate.dart';
import '../features/nutrition/data/saved_formulation_repository.dart';
import '../features/nutrition/presentation/nutrition_page.dart';
import '../features/nutrition/presentation/reports_page.dart';
import '../features/update/data/update_service.dart';
import '../features/update/domain/app_update.dart';
import '../shared/theme/app_theme.dart';
import '../shared/widgets/app_shell.dart';
import 'app_routes.dart';

class NutribovinosApp extends StatelessWidget {
  const NutribovinosApp({
    required this.config,
    this.nutritionRepository,
    super.key,
  });

  final AppConfig config;
  final NutritionRepository? nutritionRepository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Boi 888',
      debugShowCheckedModeBanner: kDebugMode,
      theme: AppTheme.light(),
      initialRoute: AppRoute.nutrition.path,
      routes: {
        AppRoute.nutrition.path: (_) {
          final navigationTab = ValueNotifier<int>(0);
          final resetRequest = ValueNotifier<int>(0);
          final savedFormulationsRequest = ValueNotifier<int>(0);
          final saveFormulationRequest = ValueNotifier<int>(0);
          return LicenseGate(
            config: config,
            child: ValueListenableBuilder<int>(
              valueListenable: navigationTab,
              builder: (context, index, _) => AppShell(
                selectedIndex: index,
                moduleNavigation: true,
                onModuleSelected: (selected) => navigationTab.value = selected,
                onReset: () => resetRequest.value++,
                onShowSavedFormulations: () => savedFormulationsRequest.value++,
                onSaveFormulation: () => saveFormulationRequest.value++,
                onCheckForUpdates: () => _checkForUpdates(context, config),
                child: index == 5
                    ? const ReportsPage()
                    : NutritionPage(
                        repository: nutritionRepository,
                        navigationTab: navigationTab,
                        resetRequest: resetRequest,
                        savedFormulationsRequest: savedFormulationsRequest,
                        saveFormulationRequest: saveFormulationRequest,
                      ),
              ),
            ),
          );
        },
      },
    );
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
      service.dispose();
    }
  }

  Future<void> _downloadUpdate(
    BuildContext context,
    AppConfig config,
    AppUpdate update,
  ) async {
    final service = UpdateService(
      currentVersion: config.appVersion,
      manifestUrl: Uri.parse(config.updateManifestUrl),
    );
    try {
      final file = await service.downloadAndVerify(update);
      if (!context.mounted) return;
      await _showUpdateMessage(
        context,
        'Atualização baixada em:\n${file.path}\n\nFeche o aplicativo e execute o arquivo baixado para instalar.',
      );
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
