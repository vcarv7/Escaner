import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/presentation/widgets/scan_item/scan_item_constants.dart';

void main() {
  group('ScanItemConstants.inicialesDe', () {
    test('toma hasta dos iniciales y devuelve vacío sin palabras', () {
      const casos = {
        'Victor Cardoso': 'VC',
        'José Luis Pérez': 'JL',
        'Pedro': 'P',
        '': '',
        '   ': '',
      };

      for (final caso in casos.entries) {
        expect(
          ScanItemConstants.inicialesDe(caso.key),
          caso.value,
          reason: 'iniciales de "${caso.key}"',
        );
      }
    });
  });
}
