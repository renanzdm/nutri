import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutribovinos_desktop/app/nutribovinos_app.dart';
import 'package:nutribovinos_desktop/core/config/app_config.dart';

import '../../support/in_memory_nutrition_repository.dart';

void main() {
  testWidgets('renders offline nutrition calculation page', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const config = AppConfig(environmentName: 'test');

    await tester.pumpWidget(
      NutribovinosApp(
        config: config,
        nutritionRepository: InMemoryNutritionRepository(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nutrição de precisão'), findsOneWidget);
    expect(find.text('Entrada'), findsWidgets);
    expect(find.text('Precificacao'), findsNothing);
    expect(find.text('Alimentos'), findsOneWidget);
    expect(find.text('Formulação'), findsOneWidget);
    expect(find.text('Misturador'), findsOneWidget);
    expect(find.text('Carregar'), findsNothing);
    expect(find.text('Salvar'), findsNothing);
    expect(find.text('Restaurar padrões'), findsOneWidget);
    expect(find.text('Mercado e custo'), findsOneWidget);
    Future<void> navigateTo(String label) async {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    await navigateTo('Alimentos');
    expect(find.text('Buscar alimento'), findsOneWidget);
    expect(find.text('Adicionar alimento'), findsOneWidget);
    await tester.tap(find.text('Adicionar coluna'));
    await tester.pumpAndSettle();
    final columnDialogFields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(columnDialogFields.at(0), 'Fonte');
    await tester.enterText(columnDialogFields.at(1), 'kg');
    await tester.tap(find.text('Adicionar').last);
    await tester.pumpAndSettle();
    expect(find.text('Fonte (kg)'), findsOneWidget);

    await tester.tap(find.text('Adicionar alimento'));
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Text && widget.data?.contains('personalizadas') == true,
      ),
      findsOneWidget,
    );
    expect(find.text('Fonte (kg)'), findsWidgets);
    await tester.tap(find.text('Cancelar').last);
    await tester.pumpAndSettle();

    expect(find.text('Todos os grupos'), findsOneWidget);
    expect(find.text('Página 1 de 5'), findsOneWidget);

    final searchField = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.labelText == 'Buscar alimento',
    );
    await tester.enterText(searchField, 'Milho');
    await tester.pumpAndSettle();
    expect(find.text('Milho'), findsOneWidget);

    await navigateTo('Formulação');
    await navigateTo('Alimentos');
    expect(
      tester.widget<TextField>(searchField).controller?.text,
      'Milho',
    );
    await tester.tap(find.byTooltip('Limpar busca'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byTooltip('Próxima página'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Próxima página'));
    await tester.pumpAndSettle();
    expect(find.text('Página 2 de 5'), findsOneWidget);

    await navigateTo('Formulação');
    expect(find.text('Nenhum alimento adicionado'), findsOneWidget);
    expect(find.text('Adicionar alimentos'), findsOneWidget);
    expect(find.text('Formulações salvas'), findsOneWidget);
    expect(find.text('Salvar formulação'), findsOneWidget);
    expect(find.text('Consumo kg MS/dia'), findsNothing);

    await tester.ensureVisible(find.text('Adicionar alimentos'));
    await tester.tap(find.text('Adicionar alimentos'));
    await tester.pumpAndSettle();
    expect(find.text('Buscar alimento ou grupo'), findsOneWidget);
    await tester.tap(find.text('Silagem de Milho'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Consumo kg MS/dia'), findsOneWidget);
    expect(find.text('Custo por dia'), findsWidgets);
    expect(find.text('Custo kg MO'), findsOneWidget);
    expect(find.text('Matéria seca %'), findsOneWidget);
    expect(find.text('Detalhe por alimento'), findsNothing);
    expect(find.byTooltip('Remover Silagem de Milho'), findsOneWidget);

    await navigateTo('Misturador');
    expect(find.text('MISTURADOR 1'), findsOneWidget);
    expect(find.text('MISTURADOR 2'), findsOneWidget);
    expect(find.text('MISTURADOR 3'), findsOneWidget);
    expect(find.text('Batelada (kg)'), findsNWidgets(3));
    expect(find.text('IMO (kg/dia) - Média'), findsNWidgets(4));
    expect(find.text('Tipo'), findsOneWidget);
    expect(find.text('TOTAL'), findsNWidgets(4));
    expect(find.text('Adicionar alimentos'), findsOneWidget);

    await tester.tap(find.text('Adicionar alimentos'));
    await tester.pumpAndSettle();
    expect(find.text('Adicionar alimentos ao misturador'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Milho Grão');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Milho Grão').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Milho Grão'), findsNWidgets(4));

    await navigateTo('Rentabilidade');
    expect(find.text('Desempenho do lote'), findsOneWidget);
    expect(find.text('Custos'), findsOneWidget);
    expect(find.text('Resultado econômico'), findsOneWidget);
  });
}
