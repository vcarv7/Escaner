import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';
import 'package:escaner_1/presentation/widgets/scan_item/scan_item_constants.dart';

void main() {
  ScanRecord rec(String code, DateTime cuando) => ScanRecord(
        id: code,
        code: code,
        type: ScanType.solapine,
        scannedAt: cuando,
        eventos: [
          EventoScan(evento: Evento.desayuno, timestamp: cuando),
        ],
        status: ScanStatus.reserved,
      );

  group('ScanItemConstants.ultimosN', () {
    final base = DateTime(2026, 10, 9, 8);
    final records = [
      rec('A', base), // 8:00
      rec('B', base.add(const Duration(minutes: 3))), // 8:03
      rec('C', base.add(const Duration(minutes: 1))), // 8:01
      rec('D', base.add(const Duration(minutes: 4))), // 8:04
      rec('E', base.add(const Duration(minutes: 2))), // 8:02
    ];

    test('devuelve los n más recientes, más nuevo primero', () {
      final result =
          ScanItemConstants.ultimosN(records, 3, descendente: true);

      expect(result.map((r) => r.code), ['D', 'B', 'E']);
    });

    test('con ascendente los devuelve del más viejo al más nuevo', () {
      final result =
          ScanItemConstants.ultimosN(records, 3, descendente: false);

      expect(result.map((r) => r.code), ['E', 'B', 'D']);
    });

    test('con menos registros que n devuelve todos', () {
      final result = ScanItemConstants.ultimosN(
        records.take(2).toList(),
        3,
        descendente: true,
      );

      expect(result, hasLength(2));
    });

    test('lista vacía devuelve vacío', () {
      expect(
        ScanItemConstants.ultimosN(const [], 3, descendente: true),
        isEmpty,
      );
    });
  });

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
