/// Formats a rouble [value] with grouped digits, or "Unavailable" if absent.
///
/// Whole amounts show no decimals; others show two.
String rub(num? value) {
  if (value == null) return 'Unavailable';
  final digits = value is int
      ? value.toString()
      : value.toStringAsFixed(value % 1 == 0 ? 0 : 2);
  return '₽${_groupDigits(digits)}';
}

/// Formats a count with grouped digits and leaves any fraction unrounded.
String formatCount(num value) {
  if (value == 0) return '0';
  return _groupDigits(
    value is double && value % 1 == 0
        ? value.toStringAsFixed(0)
        : value.toString(),
  );
}

String _groupDigits(String digits) {
  final exponent = digits.indexOf('e');
  var point = digits.indexOf('.');
  if (exponent != -1) {
    // Tiny counts already have no whole digits to group. Very large doubles
    // are emitted in scientific notation even by toStringAsFixed.
    if (digits.codeUnitAt(exponent + 1) == 0x2d) return digits;
    final places = int.parse(digits.substring(exponent + 1));
    digits = point == -1
        ? '${digits.substring(0, exponent)}${'0' * places}'
        : '${digits.substring(0, point)}'
              '${digits.substring(point + 1, exponent)}'
              '${'0' * (places - (exponent - point - 1))}';
    point = -1;
  }
  final start = digits.startsWith('-') ? 1 : 0;
  final end = point == -1 ? digits.length : point;
  if (end - start <= 3) return digits;
  final first = digits.codeUnitAt(start);
  if (first < 0x30 || first > 0x39) return digits;

  final grouped = StringBuffer();
  for (var index = 0; index < end; index++) {
    if (index > start && (end - index) % 3 == 0) grouped.write(',');
    grouped.writeCharCode(digits.codeUnitAt(index));
  }
  if (point != -1) grouped.write(digits.substring(point));
  return grouped.toString();
}
