class BrDecimalFormatter {
  const BrDecimalFormatter();

  double? parseDecimal(String value) {
    final input = value.trim().replaceAll(' ', '');
    if (input.isEmpty) {
      return null;
    }

    final lastComma = input.lastIndexOf(',');
    final lastDot = input.lastIndexOf('.');
    final normalized = lastComma >= 0 && lastDot >= 0
        ? lastComma > lastDot
            ? input.replaceAll('.', '').replaceAll(',', '.')
            : input.replaceAll(',', '')
        : input.replaceAll(',', '.');

    if (normalized.isEmpty) {
      return null;
    }

    return double.tryParse(normalized);
  }

  double? parsePercent(String value) {
    final parsed = parseDecimal(value);

    if (parsed == null) {
      return null;
    }

    return parsed / 100;
  }

  String formatMoneyFromCents(int cents) {
    final value = cents / 100;

    return 'R\$ ${value.toStringAsFixed(2).replaceAll('.', ',')}';
  }
}
