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

    expect(find.text('Nutricao de vacas e bois'), findsOneWidget);
    expect(find.text('Entrada'), findsWidgets);
    expect(find.text('Precificacao'), findsNothing);
    expect(find.text('Alimentos'), findsOneWidget);
    expect(find.text('Formulacao'), findsOneWidget);
    expect(find.text('Misturador'), findsOneWidget);
    expect(find.text('Carregar'), findsNothing);
    expect(find.text('Salvar'), findsNothing);
    expect(find.text('Restaurar padroes'), findsOneWidget);
    expect(find.byTooltip('Recolher cabecalho'), findsOneWidget);

    await tester.tap(find.byTooltip('Recolher cabecalho'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Expandir cabecalho'), findsOneWidget);

    await tester.tap(find.byTooltip('Expandir cabecalho'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Recolher cabecalho'), findsOneWidget);

    expect(find.text('Mercado e custo'), findsOneWidget);
    final tabController = DefaultTabController.of(
      tester.element(find.byType(TabBar)),
    );
    tabController.animateTo(1);
    await tester.pumpAndSettle();
    expect(find.text('Buscar alimento'), findsOneWidget);
    expect(find.text('Adicionar alimento'), findsOneWidget);
    expect(find.text('Todos os grupos'), findsOneWidget);
    expect(find.text('Pagina 1 de 5'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Proxima pagina'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Proxima pagina'));
    await tester.pumpAndSettle();
    expect(find.text('Pagina 2 de 5'), findsOneWidget);

    tabController.animateTo(2);
    await tester.pumpAndSettle();
    expect(find.text('Nenhum alimento adicionado'), findsOneWidget);
    expect(find.text('Adicionar alimentos'), findsOneWidget);
    expect(find.text('Formulacoes salvas'), findsOneWidget);
    expect(find.text('Salvar formulacao'), findsOneWidget);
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
    expect(find.text('Materia seca %'), findsOneWidget);
    expect(find.text('Detalhe por alimento'), findsNothing);
    expect(find.byTooltip('Remover Silagem de Milho'), findsOneWidget);

    tabController.index = 3;
    await tester.pumpAndSettle();
    expect(tabController.index, 3);
    expect(find.text('Capacidade misturador 1'), findsOneWidget);
    expect(find.text('MISTURADOR 3'), findsOneWidget);
    expect(find.text('M1 concentrado kg/dia'), findsOneWidget);
    expect(find.text('INGREDIENTES ALOCADOS'), findsOneWidget);
    expect(find.text('Diferenca'), findsOneWidget);

    tabController.index = 4;
    await tester.pumpAndSettle();
    expect(find.text('DESEMPENHO DO LOTE'), findsOneWidget);
    expect(find.text('CUSTOS'), findsOneWidget);
    expect(find.text('RESULTADO ECONOMICO'), findsOneWidget);
  });
}
