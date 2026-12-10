import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:nutribovinos_desktop/app/nutribovinos_app.dart';
import 'package:nutribovinos_desktop/core/config/app_config.dart';

import 'support/in_memory_nutrition_repository.dart';

void main() {
  testWidgets('renders the desktop nutrition shell', (tester) async {
    const config = AppConfig(environmentName: 'test');
    final originalSize = tester.view.physicalSize;
    final originalDevicePixelRatio = tester.view.devicePixelRatio;
    addTearDown(() {
      tester.view.physicalSize = originalSize;
      tester.view.devicePixelRatio = originalDevicePixelRatio;
    });
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(
      NutribovinosApp(
        config: config,
        nutritionRepository: InMemoryNutritionRepository(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nutrição de precisão'), findsOneWidget);
    expect(find.text('Mercado e custo'), findsOneWidget);

    await tester.tap(find.text('Rentabilidade').first);
    await tester.pump(const Duration(milliseconds: 100));

    final tabs = tester.widget<IndexedStack>(find.byType(IndexedStack));
    expect(tabs.index, 4);
  });
}
