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
        : lastComma >= 0
            ? input.replaceAll(',', '.')
            : _normalizeDots(input);

    if (normalized.isEmpty) {
      return null;
    }

    return double.tryParse(normalized);
  }

  String _normalizeDots(String input) {
    final dotCount = '.'.allMatches(input).length;
    if (dotCount > 1) {
      return input.replaceAll('.', '');
    }

    final dotIndex = input.indexOf('.');
    if (dotIndex >= 0 && input.length - dotIndex - 1 == 3) {
      return input.replaceAll('.', '');
    }

    return input;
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
