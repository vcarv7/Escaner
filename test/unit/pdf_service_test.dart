import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:escaner_1/data/services/hoja_torpedo_builder.dart';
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
      personaId: 'p-$code',
      personaNombre: 'Ana Pérez',
      personaSolapine: 'T103602',
      personaArea: 'Docencia',
      eventos: eventos,
      status: status,
    );
  }

  test('genera un PDF válido con las hojas del modelo oficial', () async {
    final records = [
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
    ];
    final hojas = HojaTorpedoBuilder.build(
      records: records,
      categoriaNombreDe: (_) => null,
    );

    final bytes = await PdfService.generatePdfBytes(
      hojas: hojas,
      cajero: 'operador',
    );

    expect(hojas, hasLength(1));
    expect(bytes.length, greaterThan(1000));
    expect(latin1.decode(bytes.take(4).toList()), '%PDF');
  });
}
