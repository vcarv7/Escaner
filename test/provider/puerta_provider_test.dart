import 'package:escaner_1/data/services/scan_selection_storage_service.dart';
import 'package:escaner_1/presentation/providers/puerta_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('PuertaProvider.init', () {
    test('restaura una puerta válida guardada', () async {
      await ScanSelectionStorageService.savePuerta('111');

      final provider = PuertaProvider();
      await provider.init();

      expect(provider.puertaSeleccionada, '111');
      expect(provider.tienePuertaSeleccionada, isTrue);
    });

    test('ignora una puerta que no existe en el catálogo', () async {
      await ScanSelectionStorageService.savePuerta('999');

      final provider = PuertaProvider();
      await provider.init();

      expect(provider.puertaSeleccionada, isNull);
      expect(provider.tienePuertaSeleccionada, isFalse);
    });

    test('sin puerta guardada no elige puerta', () async {
      final provider = PuertaProvider();
      await provider.init();

      expect(provider.puertaSeleccionada, isNull);
    });
  });

  group('PuertaProvider persistencia', () {
    test('seleccionarPuerta guarda y un provider nuevo la restaura', () async {
      final provider = PuertaProvider();
      await provider.init();

      provider.seleccionarPuerta('112');
      await pumpEventQueue();

      final provider2 = PuertaProvider();
      await provider2.init();

      expect(provider2.puertaSeleccionada, '112');
    });

    test('limpiarPuerta borra la puerta guardada', () async {
      await ScanSelectionStorageService.savePuerta('111');
      final provider = PuertaProvider();
      await provider.init();

      provider.limpiarPuerta();
      await pumpEventQueue();

      expect(provider.puertaSeleccionada, isNull);
      expect(await ScanSelectionStorageService.loadPuerta(), isNull);
    });
  });
}
