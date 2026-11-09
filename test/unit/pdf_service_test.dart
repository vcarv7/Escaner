import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:escaner_1/data/services/pdf_service.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';

void main() {
  ScanRecord record({
    required String code,
    required DateTime scannedAt,
    required List<EventoScan> eventos,
    ScanStatus status = ScanStatus.reserved,
  }) {
    return ScanRecord(
      id: code,
      code: code,
      type: ScanType.solapine,
      scannedAt: scannedAt,
      personaNombre: 'Ana Pérez',
      personaSolapine: 'T103602',
      personaArea: 'Docencia',
      eventos: eventos,
      status: status,
    );
  }

  test('genera un PDF válido con las filas del reporte', () async {
    final bytes = await PdfService.generatePdfBytes(
      records: [
        record(
          code: 'ABC001',
          scannedAt: DateTime(2026, 11, 9, 8, 0),
          eventos: [
            EventoScan(
              evento: Evento.desayuno,
              timestamp: DateTime(2026, 11, 9, 8, 0, 5),
              puerta: '121',
              status: ScanStatus.reserved,
            ),
            EventoScan(
              evento: Evento.almuerzo,
              timestamp: DateTime(2026, 11, 9, 12, 0, 5),
              puerta: '121',
              status: ScanStatus.denied,
            ),
          ],
        ),
      ],
      filtroResumen:
          'Fecha: Hoy | Eventos: Desayuno | Puertas: 121 | Denegados: Todos',
      generadoEn: DateTime(2026, 11, 9, 15, 30),
    );

    expect(bytes.length, greaterThan(1000));
    expect(latin1.decode(bytes.take(4).toList()), '%PDF');
  });
}
