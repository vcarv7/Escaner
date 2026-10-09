import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/data/services/filter_service.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';
import 'package:escaner_1/presentation/providers/settings_provider.dart';

void main() {
  final dia = DateTime(2026, 10, 9, 8, 30);

  ScanRecord record({
    required String code,
    Evento? evento,
    String? puerta,
    DateTime? scannedAt,
  }) {
    return ScanRecord(
      id: code,
      code: code,
      type: ScanType.solapine,
      scannedAt: scannedAt ?? dia,
      eventos: [
        if (evento != null)
          EventoScan(
            evento: evento,
            timestamp: scannedAt ?? dia,
            puerta: puerta,
          ),
      ],
      status: ScanStatus.reserved,
    );
  }

  FiltroData filtro({
    List<Evento> eventos = const [],
    List<String> puertas = const [],
  }) {
    return FiltroData(
      fecha: DateTime(2026, 10, 9),
      eventos: eventos,
      puertas: puertas,
    );
  }

  group('FilterService con selección múltiple', () {
    final records = [
      record(code: 'A', evento: Evento.desayuno, puerta: '111'),
      record(code: 'B', evento: Evento.almuerzo, puerta: '112'),
      record(code: 'C', evento: Evento.comida, puerta: '111'),
    ];

    test('listas vacías no filtran por evento ni puerta', () {
      final result = FilterService.aplicarFiltros(records, filtro());

      expect(result, hasLength(3));
    });

    test('varios eventos: basta que coincida uno (OR)', () {
      final result = FilterService.aplicarFiltros(
        records,
        filtro(eventos: [Evento.desayuno, Evento.comida]),
      );

      expect(result.map((r) => r.code), ['A', 'C']);
    });

    test('varias puertas: basta que coincida una (OR)', () {
      final result = FilterService.aplicarFiltros(
        records,
        filtro(puertas: ['112']),
      );

      expect(result.map((r) => r.code), ['B']);
    });

    test('eventos y puertas a la vez: AND entre dimensiones', () {
      final result = FilterService.aplicarFiltros(
        records,
        filtro(
          eventos: [Evento.desayuno, Evento.almuerzo],
          puertas: ['111'],
        ),
      );

      expect(result.map((r) => r.code), ['A']);
    });

    test('la fecha sigue filtrando igual', () {
      final otros = [
        ...records,
        record(
          code: 'D',
          evento: Evento.desayuno,
          puerta: '111',
          scannedAt: DateTime(2026, 10, 8),
        ),
      ];

      final result = FilterService.aplicarFiltros(
        otros,
        filtro(eventos: [Evento.desayuno]),
      );

      expect(result.map((r) => r.code), ['A']);
    });
  });
}
