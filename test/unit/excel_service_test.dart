import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/data/services/excel_service.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';

void main() {
  ScanRecord record({
    required String code,
    String? nombre,
    String? solapin,
    required DateTime scannedAt,
    required List<EventoScan> eventos,
    ScanStatus status = ScanStatus.reserved,
  }) {
    return ScanRecord(
      id: code,
      code: code,
      type: ScanType.solapine,
      scannedAt: scannedAt,
      personaNombre: nombre,
      personaSolapine: solapin,
      eventos: eventos,
      status: status,
    );
  }

  group('ExcelService.buildRows', () {
    test('una persona con dos eventos produce dos filas con sus datos', () {
      final r = record(
        code: 'ABC001',
        nombre: 'Juan Perez',
        solapin: '001',
        scannedAt: DateTime(2026, 10, 9, 8, 0),
        eventos: [
          EventoScan(
            evento: Evento.desayuno,
            timestamp: DateTime(2026, 10, 9, 8, 0),
            puerta: '111',
          ),
          EventoScan(
            evento: Evento.almuerzo,
            timestamp: DateTime(2026, 10, 9, 12, 30),
            puerta: '112',
          ),
        ],
      );

      final rows = ExcelService.buildRows([r]);

      expect(rows, hasLength(2));
      expect(rows[0], [
        '1', 'Juan Perez', '001', 'Desayuno', '111',
        'Reservado', '09/10/26 08:00', 'solapine',
      ]);
      expect(rows[1], [
        '2', 'Juan Perez', '001', 'Almuerzo', '112',
        'Reservado', '09/10/26 12:30', 'solapine',
      ]);
    });

    test('los registros salen ordenados por último escaneo', () {
      final viejo = record(
        code: 'A',
        solapin: 'A1',
        scannedAt: DateTime(2026, 10, 9, 8, 0),
        eventos: [
          EventoScan(evento: Evento.desayuno, timestamp: DateTime(2026, 10, 9, 8, 0)),
        ],
      );
      final reciente = record(
        code: 'B',
        solapin: 'B1',
        scannedAt: DateTime(2026, 10, 8, 8, 0),
        eventos: [
          EventoScan(evento: Evento.almuerzo, timestamp: DateTime(2026, 10, 9, 13, 0)),
        ],
      );

      final rows = ExcelService.buildRows([viejo, reciente]);

      expect(rows.map((r) => r[2]), ['B1', 'A1']);
    });

    test('el estado es el del evento, no el global del registro', () {
      final r = record(
        code: 'ABC001',
        solapin: '001',
        scannedAt: DateTime(2026, 10, 9, 8, 0),
        status: ScanStatus.denied,
        eventos: [
          EventoScan(
            evento: Evento.desayuno,
            timestamp: DateTime(2026, 10, 9, 8, 0),
            status: ScanStatus.reserved,
          ),
          EventoScan(
            evento: Evento.desayuno,
            timestamp: DateTime(2026, 10, 9, 9, 0),
            status: ScanStatus.denied,
          ),
        ],
      );

      final rows = ExcelService.buildRows([r]);

      expect(rows[0][5], 'Reservado');
      expect(rows[1][5], 'Acceso Denegado');
    });

    test('registro sin eventos deja una fila sin datos de evento', () {
      final r = record(
        code: 'XYZ999',
        scannedAt: DateTime(2026, 10, 9, 8, 0),
        eventos: const [],
        status: ScanStatus.inactive,
      );

      final rows = ExcelService.buildRows([r]);

      expect(rows, hasLength(1));
      expect(rows[0][1], isEmpty);
      expect(rows[0][3], isEmpty);
      expect(rows[0][5], 'No encontrado en lista');
    });
  });
}
