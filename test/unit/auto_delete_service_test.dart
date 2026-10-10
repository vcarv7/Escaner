import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/data/services/auto_delete_service.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';

void main() {
  final ahora = DateTime.now();

  ScanRecord record(
    String code,
    Duration sinActividad, {
    bool conScannedAtViejo = false,
  }) {
    final ultimaActividad = ahora.subtract(sinActividad);
    return ScanRecord(
      id: code,
      code: code,
      type: ScanType.solapine,
      scannedAt: conScannedAtViejo
          ? ahora.subtract(const Duration(days: 40))
          : ultimaActividad,
      eventos: [
        EventoScan(evento: Evento.desayuno, timestamp: ultimaActividad),
      ],
      status: ScanStatus.reserved,
    );
  }

  group('AutoDeleteService.revisarScanRecords', () {
    test('un registro viejo pero con actividad reciente no expira', () {
      final r = record('A', const Duration(days: 1), conScannedAtViejo: true);

      final notif = AutoDeleteService.revisarScanRecords([r], []);

      expect(notif.recordsRestantes, hasLength(1));
      expect(notif.itemsMovidosAPapelera, 0);
    });

    test('sin actividad por 16 días se mueve a la papelera', () {
      final r = record('A', const Duration(days: 16));

      final notif = AutoDeleteService.revisarScanRecords([r], []);

      expect(notif.recordsRestantes, isEmpty);
      expect(notif.itemsMovidosAPapelera, 1);
      expect(notif.trashActualizada, hasLength(1));
    });

    test('en papelera con 31 días sin actividad se elimina', () {
      final r = record('A', const Duration(days: 31));

      final notif = AutoDeleteService.revisarScanRecords([], [r]);

      expect(notif.trashActualizada, isEmpty);
      expect(notif.itemsEliminados, 1);
    });

    test('en papelera con 14 días sin actividad se conserva', () {
      final r = record('A', const Duration(days: 14));

      final notif = AutoDeleteService.revisarScanRecords([], [r]);

      expect(notif.trashActualizada, hasLength(1));
      expect(notif.itemsEliminados, 0);
    });
  });
}
