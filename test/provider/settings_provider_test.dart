import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';
import 'package:escaner_1/presentation/providers/settings_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SettingsProvider - filtro de fecha persistido', () {
    test('única guardada con fecha vieja arranca en HOY (rodante)', () async {
      final ayer = DateTime.now().subtract(const Duration(days: 1));
      SharedPreferences.setMockInitialValues({
        'filtro_tipo_rango': TipoRangoFecha.unico.index,
        'filtro_fecha': ayer.millisecondsSinceEpoch,
      });

      final provider = SettingsProvider();
      await provider.init();

      final hoy = DateTime.now();
      expect(provider.filtro.tipoRango, TipoRangoFecha.unico);
      expect(provider.filtro.fecha.year, hoy.year);
      expect(provider.filtro.fecha.month, hoy.month);
      expect(provider.filtro.fecha.day, hoy.day);
    });

    test('un 0 guardado en fechaInicio/fechaFin equivale a null', () async {
      SharedPreferences.setMockInitialValues({
        'filtro_tipo_rango': TipoRangoFecha.personalizado.index,
        'filtro_fecha_inicio': 0,
        'filtro_fecha_fin': 0,
      });

      final provider = SettingsProvider();
      await provider.init();

      expect(provider.filtro.fechaInicio, isNull);
      expect(provider.filtro.fechaFin, isNull);
    });

    test('setFiltro sin fechas borra las claves guardadas', () async {
      SharedPreferences.setMockInitialValues({});

      final provider = SettingsProvider();
      await provider.init();
      await provider.setFiltro(FiltroData(fecha: DateTime.now()));

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('filtro_fecha_inicio'), isNull);
      expect(prefs.getInt('filtro_fecha_fin'), isNull);
    });

    test('setFiltro con rango persiste y recarga ambas fechas', () async {
      SharedPreferences.setMockInitialValues({});

      final provider = SettingsProvider();
      await provider.init();
      await provider.setFiltro(FiltroData(
        fecha: DateTime.now(),
        tipoRango: TipoRangoFecha.personalizado,
        fechaInicio: DateTime(2026, 10, 1),
        fechaFin: DateTime(2026, 10, 9),
      ));

      final provider2 = SettingsProvider();
      await provider2.init();
      expect(provider2.filtro.fechaInicio, DateTime(2026, 10, 1));
      expect(provider2.filtro.fechaFin, DateTime(2026, 10, 9));
    });

    test('los tipos de denegado persisten y recargan', () async {
      SharedPreferences.setMockInitialValues({});

      final provider = SettingsProvider();
      await provider.init();
      await provider.setFiltro(FiltroData(
        fecha: DateTime.now(),
        tiposDenegados: [TipoDenegado.multiple, TipoDenegado.cruzado],
      ));

      final provider2 = SettingsProvider();
      await provider2.init();
      expect(provider2.filtro.tiposDenegados,
          [TipoDenegado.multiple, TipoDenegado.cruzado]);
    });

    test('los canales de ingreso persisten y recargan', () async {
      SharedPreferences.setMockInitialValues({});

      final provider = SettingsProvider();
      await provider.init();
      await provider.setFiltro(FiltroData(
        fecha: DateTime.now(),
        canales: [CanalIngreso.manual],
      ));

      final provider2 = SettingsProvider();
      await provider2.init();
      expect(provider2.filtro.canales, [CanalIngreso.manual]);
    });

    test('un canal guardado que ya no existe se descarta', () async {
      SharedPreferences.setMockInitialValues({
        'filtro_canales': ['manual', 'telepatia'],
      });

      final provider = SettingsProvider();
      await provider.init();

      expect(provider.filtro.canales, [CanalIngreso.manual]);
    });

    test('las credenciales y los tipos de tarjeta persisten', () async {
      SharedPreferences.setMockInitialValues({});

      final provider = SettingsProvider();
      await provider.init();
      await provider.setFiltro(FiltroData(
        fecha: DateTime.now(),
        credenciales: [ScanType.tarjeta],
        tiposTarjeta: ['Nuevo Ingreso'],
      ));

      final provider2 = SettingsProvider();
      await provider2.init();
      expect(provider2.filtro.credenciales, [ScanType.tarjeta]);
      expect(provider2.filtro.tiposTarjeta, ['Nuevo Ingreso']);
    });

    test('una credencial guardada que ya no existe se descarta', () async {
      SharedPreferences.setMockInitialValues({
        'filtro_credenciales': ['tarjeta', 'telepatia'],
      });

      final provider = SettingsProvider();
      await provider.init();

      expect(provider.filtro.credenciales, [ScanType.tarjeta]);
    });
  });

  group('SettingsProvider - feedback del escaneo', () {
    test('sin preferencia guardada el escaneo suena por defecto', () async {
      SharedPreferences.setMockInitialValues({});

      final provider = SettingsProvider();
      await provider.init();

      expect(provider.scanFeedback, ScanFeedback.sound);
    });

    test('un "ninguno" guardado por el operador se respeta', () async {
      SharedPreferences.setMockInitialValues({
        'scan_feedback': ScanFeedback.none.index,
      });

      final provider = SettingsProvider();
      await provider.init();

      expect(provider.scanFeedback, ScanFeedback.none);
    });
  });
}
