import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/data/services/auto_delete_service.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';

void main() {
  final ahora = DateTime.now();

  ScanRecord record(String code, List<DateTime> fechas) => ScanRecord(
        id: code,
        code: code,
        type: ScanType.solapine,
        scannedAt: fechas.first,
        eventos: [
          for (final fecha in fechas)
            EventoScan(evento: Evento.desayuno, timestamp: fecha),
        ],
        status: ScanStatus.reserved,
      );

  group('AutoDeleteService.revisarScanRecords', () {
    test('un escaneo de 29 días se conserva tal cual', () {
      final r = record('A', [ahora.subtract(const Duration(days: 29))]);

      final notif = AutoDeleteService.revisarScanRecords([r]);

      expect(notif.recordsRestantes, hasLength(1));
      expect(notif.recordsRestantes.single.eventos, hasLength(1));
      expect(notif.eventosPodados, 0);
      expect(notif.itemsEliminados, 0);
    });

    test('el ejemplo: el escaneo viejo se poda y el registro conserva el nuevo',
        () {
      // El del "día 10" tiene 30 días; el del "día 11", 29.
      final viejo = ahora.subtract(const Duration(days: 30));
      final nuevo = ahora.subtract(const Duration(days: 29));

      final notif = AutoDeleteService.revisarScanRecords([
        record('A', [viejo, nuevo]),
      ]);

      expect(notif.recordsRestantes, hasLength(1));
      final restante = notif.recordsRestantes.single;
      expect(restante.eventos, hasLength(1));
      expect(restante.eventos.single.timestamp, nuevo);
      expect(notif.eventosPodados, 1);
      expect(notif.itemsEliminados, 0);
    });

    test('cuando vence el último escaneo, el solapín se elimina', () {
      final notif = AutoDeleteService.revisarScanRecords([
        record('A', [
          ahora.subtract(const Duration(days: 31)),
          ahora.subtract(const Duration(days: 30)),
        ]),
      ]);

      expect(notif.recordsRestantes, isEmpty);
      expect(notif.itemsEliminados, 1);
      expect(notif.eventosPodados, 2);
    });

    test('los registros frescos pasan intactos', () {
      final r = record('A', [
        ahora.subtract(const Duration(days: 1)),
        ahora,
      ]);

      final notif = AutoDeleteService.revisarScanRecords([r]);

      expect(notif.recordsRestantes.single.eventos, hasLength(2));
      expect(notif.eventosPodados, 0);
      expect(notif.itemsEliminados, 0);
    });
  });
}
