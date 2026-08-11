import 'package:flutter/material.dart';

import '../core/config/app_config.dart';
import '../features/license/license_gate.dart';
import '../features/nutrition/presentation/nutrition_page.dart';
import '../shared/theme/app_theme.dart';
import 'app_routes.dart';

class NutribovinosApp extends StatelessWidget {
  const NutribovinosApp({required this.config, super.key});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nutribovinos Desktop',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      initialRoute: AppRoute.nutrition.path,
      routes: {
        AppRoute.nutrition.path: (_) => LicenseGate(
              config: config,
              child: const NutritionPage(),
            ),
      },
    );
  }
}
