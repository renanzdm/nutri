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
  });
}
