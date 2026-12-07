import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/data/services/app_update_service.dart';
import 'package:escaner_1/presentation/providers/update_monitor.dart';

class _FakeService extends AppUpdateService {
  UpdateCheck? result;
  Object? error;
  int calls = 0;

  @override
  Future<UpdateCheck> check({String? baseUrl}) async {
    calls++;
    if (error != null) throw error!;
    return result!;
  }
}

UpdateCheck _check({
  bool available = true,
  int versionCode = 1103,
  String versionName = '0.9.1',
}) => UpdateCheck(
  manifest: UpdateManifest(
    versionCode: versionCode,
    versionName: versionName,
    files: {
      'armeabi-v7a': UpdateApk(
        file: 'siga-armeabi-v7a.apk',
        versionCode: versionCode,
      ),
    },
    notes: '',
  ),
  installed: const InstalledVersion(versionCode: 1102, versionName: '0.9.0'),
  versionCode: versionCode,
  available: available,
  apkUrl: 'http://servidor/siga-armeabi-v7a.apk',
);

void main() {
  late _FakeService service;

  setUp(() => service = _FakeService());

  test('expone la actualización cuando el servidor la reporta', () async {
    service.result = _check();
    final monitor = UpdateMonitor(service: service);
    addTearDown(monitor.dispose);

    await monitor.revisar();

    expect(monitor.ultimaConsulta, isNotNull);
    expect(monitor.actualizacionDisponible?.versionCode, 1103);
    expect(monitor.chequeando, isFalse);
  });

  test('sin versión nueva no hay banner', () async {
    service.result = _check(available: false, versionCode: 1102);
    final monitor = UpdateMonitor(service: service);
    addTearDown(monitor.dispose);

    await monitor.revisar();

    expect(monitor.ultimaConsulta, isNotNull);
    expect(monitor.actualizacionDisponible, isNull);
  });

  test('un error de red no lanza ni deja banner', () async {
    service.error = Exception('sin red');
    final monitor = UpdateMonitor(service: service);
    addTearDown(monitor.dispose);

    await expectLater(monitor.revisar(), completes);

    expect(monitor.actualizacionDisponible, isNull);
    expect(monitor.chequeando, isFalse);
  });

  test('descartar oculta la versión actual', () async {
    service.result = _check();
    final monitor = UpdateMonitor(service: service);
    addTearDown(monitor.dispose);
    await monitor.revisar();

    monitor.descartar();

    expect(monitor.ultimaConsulta, isNotNull);
    expect(monitor.actualizacionDisponible, isNull);
  });

  test('una versión más nueva vuelve a mostrar el banner', () async {
    service.result = _check();
    final monitor = UpdateMonitor(service: service);
    addTearDown(monitor.dispose);
    await monitor.revisar();
    monitor.descartar();
    expect(monitor.actualizacionDisponible, isNull);

    service.result = _check(versionCode: 1104, versionName: '0.9.2');
    await monitor.revisar();

    expect(monitor.actualizacionDisponible?.versionCode, 1104);
  });

  test('el chequeo manual actualiza el estado global', () async {
    final monitor = UpdateMonitor(service: service);
    addTearDown(monitor.dispose);

    monitor.registrar(_check());
    expect(monitor.actualizacionDisponible?.versionCode, 1103);

    monitor.registrar(_check(available: false, versionCode: 1102));
    expect(monitor.actualizacionDisponible, isNull);
  });

  test('silenciar oculta la versión que se está descargando', () async {
    service.result = _check();
    final monitor = UpdateMonitor(service: service);
    addTearDown(monitor.dispose);
    await monitor.revisar();

    monitor.silenciarActual();

    expect(monitor.actualizacionDisponible, isNull);
  });

  test('al reanudar no repite el chequeo antes del intervalo mínimo', () async {
    var ahora = DateTime(2026, 12, 7, 10);
    service.result = _check();
    final monitor = UpdateMonitor(service: service, now: () => ahora);
    addTearDown(monitor.dispose);
    await monitor.revisar();
    expect(service.calls, 1);

    monitor.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await Future<void>.delayed(Duration.zero);
    expect(service.calls, 1, reason: 'pasaron menos de 5 minutos');

    ahora = ahora.add(const Duration(minutes: 6));
    monitor.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await Future<void>.delayed(Duration.zero);
    expect(service.calls, 2);
  });

  test('solicitar ver incrementa el contador que escucha el Home', () {
    final monitor = UpdateMonitor(service: service);
    addTearDown(monitor.dispose);
    var notificaciones = 0;
    monitor.addListener(() => notificaciones++);

    monitor.solicitarVerActualizacion();

    expect(monitor.solicitudesVer, 1);
    expect(notificaciones, 1);
  });

  testWidgets('start consulta tras el primer frame y no duplica', (
    tester,
  ) async {
    service.result = _check();
    final monitor = UpdateMonitor(service: service);
    addTearDown(monitor.dispose);

    monitor.start();
    monitor.start();
    // `start` registra el callback para el final del frame; se fuerza uno.
    await tester.pumpWidget(const SizedBox());
    await tester.pump();

    expect(service.calls, 1);
    expect(monitor.actualizacionDisponible?.versionCode, 1103);
  });
}
