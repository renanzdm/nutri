import 'package:flutter_test/flutter_test.dart';
import 'package:nutribovinos_desktop/app/nutribovinos_app.dart';
import 'package:nutribovinos_desktop/core/config/app_config.dart';

import 'support/in_memory_nutrition_repository.dart';

void main() {
  testWidgets('renders the desktop nutrition shell', (tester) async {
    const config = AppConfig(environmentName: 'test');

    await tester.pumpWidget(
      NutribovinosApp(
        config: config,
        nutritionRepository: InMemoryNutritionRepository(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nutricao de vacas e bois'), findsOneWidget);
    expect(find.text('Mercado e custo'), findsOneWidget);
  });
}
