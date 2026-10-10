import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/presentation/widgets/scan_item/scan_item_constants.dart';

void main() {
  group('ScanItemConstants.inicialesDe', () {
    test('dos palabras devuelven dos iniciales', () {
      expect(ScanItemConstants.inicialesDe('Victor Cardoso'), 'VC');
    });

    test('tres palabras se recortan a dos', () {
      expect(ScanItemConstants.inicialesDe('José Luis Pérez'), 'JL');
    });

    test('una palabra devuelve su letra', () {
      expect(ScanItemConstants.inicialesDe('Pedro'), 'P');
    });

    test('vacío o solo espacios devuelven cadena vacía', () {
      expect(ScanItemConstants.inicialesDe(''), '');
      expect(ScanItemConstants.inicialesDe('   '), '');
    });
  });
}
