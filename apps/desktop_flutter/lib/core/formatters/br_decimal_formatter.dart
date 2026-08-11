class BrDecimalFormatter {
  const BrDecimalFormatter();

  double? parseDecimal(String value) {
    final normalized = value.trim().replaceAll('.', '').replaceAll(',', '.');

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
