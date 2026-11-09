import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/core/utils/plan_utils.dart';

void main() {
  test('hayPocasComidas: menos de 10 y más de 0', () {
    expect(hayPocasComidas(9), isTrue);
    expect(hayPocasComidas(1), isTrue);
    expect(hayPocasComidas(10), isFalse);
    expect(hayPocasComidas(0), isFalse);
    expect(hayPocasComidas(null), isFalse);
  });
}
