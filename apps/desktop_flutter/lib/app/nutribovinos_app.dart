import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/config/app_config.dart';
import '../features/license/license_gate.dart';
import '../features/nutrition/data/saved_formulation_repository.dart';
import '../features/nutrition/presentation/nutrition_page.dart';
import '../features/nutrition/presentation/reports_page.dart';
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
}
