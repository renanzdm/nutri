import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutribovinos_build_manager/main.dart';

void main() {
  testWidgets('renders build and license manager', (tester) async {
    await tester.pumpWidget(const BuildManagerApp());
    await tester.pumpAndSettle();

    expect(find.text('Gerenciador de Builds Nutribovinos'), findsOneWidget);
    expect(find.text('Build Windows'), findsOneWidget);
    expect(find.text('Licencas'), findsOneWidget);
    expect(find.text('Repositorio GitHub'), findsOneWidget);
    expect(find.text('https://github.com/renanzdm/nutri'), findsOneWidget);

    await tester.tap(find.text('Licencas'));
    await tester.pumpAndSettle();
    expect(find.text('Validade opcional'), findsOneWidget);
    expect(find.text('Sem vencimento'), findsOneWidget);

    await tester.tap(find.text('Sem vencimento'));
    await tester.pumpAndSettle();
    expect(find.byType(CalendarDatePicker), findsOneWidget);
    Navigator.of(tester.element(find.byType(CalendarDatePicker))).pop();
    await tester.pumpAndSettle();
  });
}
