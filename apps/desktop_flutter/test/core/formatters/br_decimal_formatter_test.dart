import 'package:flutter_test/flutter_test.dart';
import 'package:nutribovinos_desktop/core/formatters/br_decimal_formatter.dart';

void main() {
  const formatter = BrDecimalFormatter();

  test('parses Brazilian decimal values', () {
    expect(formatter.parseDecimal('32,5'), 32.5);
    expect(formatter.parseDecimal('32.5'), 32.5);
    expect(formatter.parseDecimal('1.250,75'), 1250.75);
    expect(formatter.parseDecimal('1,250.75'), 1250.75);
    expect(formatter.parseDecimal('2.000.000.000'), 2000000000);
    expect(formatter.parseDecimal('2.000.000.000,50'), 2000000000.5);
    expect(formatter.parseDecimal(''), isNull);
  });

  test('parses friendly percentages into internal fractions', () {
    expect(formatter.parsePercent('32,5'), 0.325);
    expect(formatter.parsePercent('32.5'), 0.325);
  });

  test('formats cents as Brazilian currency text', () {
    expect(formatter.formatMoneyFromCents(123456), 'R\$ 1234,56');
  });
}
