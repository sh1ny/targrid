import 'package:flutter_test/flutter_test.dart';
import 'package:targrid/domain/number_text.dart';

void main() {
  test('groups the whole part without changing precision', () {
    expect(rub(1234567.5), '₽1,234,567.50');
    expect(rub(9007199254740993), '₽9,007,199,254,740,993');
    expect(rub(999.999), '₽1,000.00');
    expect(formatCount(1200), '1,200');
    expect(formatCount(1250.5), '1,250.5');
    expect(formatCount(-1250.25), '-1,250.25');
    expect(formatCount(1.25e21), '1,250,000,000,000,000,000,000');
    expect(formatCount(1.5e-8), '1.5e-8');
  });

  test('leaves small counts and a missing price alone', () {
    expect(formatCount(999.0), '999');
    expect(formatCount(0), '0');
    expect(rub(null), 'Unavailable');
  });
}
