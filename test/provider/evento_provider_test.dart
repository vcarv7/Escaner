import 'package:escaner_1/data/services/scan_selection_storage_service.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/presentation/providers/evento_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final hoy = DateTime(2026, 10, 20);
  final ayer = DateTime(2026, 10, 19);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('EventoProvider.init', () {
    test('sin nada guardado elige la franja actual', () async {
      final provider = EventoProvider(now: () => DateTime(2026, 10, 20, 7));

      await provider.init();

      expect(provider.eventoActual, Evento.desayuno);
    });

    test('restaura hoy + misma franja, incluido el evento doble', () async {
      await ScanSelectionStorageService.saveEvento(Evento.almuerzoDoble, hoy);

      final provider = EventoProvider(
        now: () => DateTime(2026, 10, 20, 12, 30),
      );
      await provider.init();

      expect(provider.eventoActual, Evento.almuerzoDoble);
    });

    test('hoy + franja distinta elige el evento de la franja actual', () async {
      await ScanSelectionStorageService.saveEvento(Evento.almuerzoDoble, hoy);

      final provider = EventoProvider(
        now: () => DateTime(2026, 10, 20, 19),
      );
      await provider.init();

      expect(provider.eventoActual, Evento.comida);
    });

    test('un evento de otro día se reemplaza por la franja actual', () async {
      await ScanSelectionStorageService.saveEvento(Evento.almuerzoDoble, ayer);

      final provider = EventoProvider(
        now: () => DateTime(2026, 10, 20, 12, 30),
      );
      await provider.init();

      expect(provider.eventoActual, Evento.almuerzo);
    });

    test('fuera de franja restaura el evento guardado de hoy', () async {
      await ScanSelectionStorageService.saveEvento(Evento.comidaDoble, hoy);

      final provider = EventoProvider(
        now: () => DateTime(2026, 10, 20, 23),
      );
      await provider.init();

      expect(provider.eventoActual, Evento.comidaDoble);
    });

    test('fuera de franja y sin nada guardado no elige evento', () async {
      final provider = EventoProvider(now: () => DateTime(2026, 10, 20, 16));

      await provider.init();

      expect(provider.eventoActual, isNull);
    });
  });

  group('EventoProvider persistencia', () {
    test('seleccionarEvento persiste y un provider nuevo lo restaura', () async {
      final ahora = DateTime(2026, 10, 20, 12, 30);
      final provider = EventoProvider(now: () => ahora);

      provider.seleccionarEvento(Evento.almuerzoDoble);
      await pumpEventQueue();

      final provider2 = EventoProvider(now: () => ahora);
      await provider2.init();

      expect(provider2.eventoActual, Evento.almuerzoDoble);
    });

    test('limpiarEvento borra la selección guardada', () async {
      await ScanSelectionStorageService.saveEvento(Evento.comida, hoy);
      final provider = EventoProvider(now: () => DateTime(2026, 10, 20, 19));
      await provider.init();

      provider.limpiarEvento();
      await pumpEventQueue();

      expect(provider.eventoActual, isNull);
      expect(await ScanSelectionStorageService.loadEvento(), isNull);
    });
  });
}
