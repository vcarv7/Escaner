import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/presentation/widgets/scan_item/scan_item_constants.dart';

void main() {
  group('ScanItemConstants.getCountText', () {
    test('sin resultados usa el texto del EmptyState', () {
      expect(ScanItemConstants.getCountText(0, 0), 'Sin resultados');
    });

    test('singular y plural por tipo', () {
      expect(ScanItemConstants.getCountText(1, 0), '1 Solapín');
      expect(ScanItemConstants.getCountText(0, 2), '2 Tarjetas');
      expect(ScanItemConstants.getCountText(1, 1), '1 Solapín y 1 Tarjeta');
    });
  });
}
