import 'package:escaner_1/data/services/scan_selection_storage_service.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ScanSelectionStorageService evento', () {
    test('round-trip de evento + fecha local', () async {
      final fecha = DateTime(2026, 10, 20, 18, 30);

      await ScanSelectionStorageService.saveEvento(
        Evento.almuerzoDoble,
        fecha,
      );
      final guardado = await ScanSelectionStorageService.loadEvento();

      expect(guardado, isNotNull);
      expect(guardado!.evento, Evento.almuerzoDoble);
      // La hora no se guarda: la fecha identifica el día local.
      expect(guardado.fecha, DateTime(2026, 10, 20));
      expect(guardado.esDeHoy(DateTime(2026, 10, 20, 23, 59)), isTrue);
      expect(guardado.esDeHoy(DateTime(2026, 10, 21, 0, 1)), isFalse);
    });

    test('sin datos guardados devuelve null', () async {
      expect(await ScanSelectionStorageService.loadEvento(), isNull);
    });

    test('un nombre de evento desconocido se descarta', () async {
      SharedPreferences.setMockInitialValues({
        'evento_seleccionado': 'merienda',
        'evento_seleccionado_fecha': '2026-10-20',
      });

      expect(await ScanSelectionStorageService.loadEvento(), isNull);
    });

    test('clearEvento borra el evento y su fecha', () async {
      await ScanSelectionStorageService.saveEvento(
        Evento.comida,
        DateTime(2026, 10, 20),
      );

      await ScanSelectionStorageService.clearEvento();

      expect(await ScanSelectionStorageService.loadEvento(), isNull);
    });
  });

  group('ScanSelectionStorageService puerta', () {
    test('round-trip de puerta', () async {
      await ScanSelectionStorageService.savePuerta('111');

      expect(await ScanSelectionStorageService.loadPuerta(), '111');

      await ScanSelectionStorageService.clearPuerta();

      expect(await ScanSelectionStorageService.loadPuerta(), isNull);
    });

    test('sin puerta guardada devuelve null', () async {
      expect(await ScanSelectionStorageService.loadPuerta(), isNull);
    });
  });
}
