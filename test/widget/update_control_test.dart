import 'dart:async';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/core/constants/app_constants.dart';
import 'package:escaner_1/data/services/app_update_service.dart';
import 'package:escaner_1/presentation/widgets/settings/about_card.dart';
import 'package:escaner_1/presentation/widgets/settings/update_control.dart';
import 'package:escaner_1/presentation/providers/update_monitor.dart';

/// Servicio falso: sin red ni canal nativo.
class FakeAppUpdateService extends AppUpdateService {
  UpdateCheck? checkResult;
  Object? checkError;
  Object? downloadError;

  /// Deja la descarga colgada hasta que la UI cancele.
  bool gateDownload = false;

  final List<CancelToken?> cancelTokens = [];
  int installCalls = 0;
  bool installResult = true;

  InstalledVersion installed = const InstalledVersion(
    versionCode: 2,
    versionName: '0.9.0',
  );

  @override
  Future<InstalledVersion> installedVersion() async => installed;

  @override
  Future<UpdateCheck> check({String? baseUrl}) async {
    if (checkError != null) throw checkError!;
    return checkResult!;
  }

  @override
  Future<String> downloadApk(
    String url, {
    void Function(int received, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    cancelTokens.add(cancelToken);
    onProgress?.call(50, 100);
    if (downloadError != null) throw downloadError!;
    if (gateDownload) {
      final completer = Completer<void>();
      unawaited(cancelToken?.whenCancel.then((_) => completer.complete()));
      await completer.future;
      throw DioException(
        requestOptions: RequestOptions(path: url),
        type: DioExceptionType.cancel,
      );
    }
    return '/tmp/siga-update.apk';
  }

  @override
  Future<bool> installApk(String path) async {
    installCalls++;
    return installResult;
  }
}

UpdateCheck _check({bool available = true}) => UpdateCheck(
  manifest: const UpdateManifest(
    versionCode: 3,
    versionName: '0.9.1',
    files: {
      'armeabi-v7a': UpdateApk(file: 'siga-armeabi-v7a.apk', versionCode: 1103),
    },
    notes: 'Correcciones',
  ),
  installed: const InstalledVersion(versionCode: 1102, versionName: '0.9.0'),
  versionCode: 1103,
  available: available,
  apkUrl: 'http://servidor/siga-armeabi-v7a.apk',
);

void main() {
  late FakeAppUpdateService service;

  setUp(() {
    service = FakeAppUpdateService();
  });

  Future<void> montar(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(600, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: UpdateControl(service: service)),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('arranca con el botón de buscar actualización', (tester) async {
    await montar(tester);

    expect(find.text('Buscar actualización'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('settings_update_cancel_button')),
      findsNothing,
    );
  });

  testWidgets('al día avisa que no hay nada nuevo', (tester) async {
    service.checkResult = _check(available: false);
    await montar(tester);

    await tester.tap(
      find.byKey(const ValueKey('settings_update_check_button')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ya tienes la última versión.'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('settings_update_check_button')),
      findsOneWidget,
    );
  });

  testWidgets('disponible: la descarga muestra progreso y cancelar', (
    tester,
  ) async {
    service.checkResult = _check();
    service.gateDownload = true;
    await montar(tester);

    await tester.tap(
      find.byKey(const ValueKey('settings_update_check_button')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Nueva versión: 0.9.1'), findsOneWidget);
    // Sin notas ni commit messages en el aviso.
    expect(find.text('Correcciones'), findsNothing);

    await tester.tap(
      find.byKey(const ValueKey('settings_update_download_button')),
    );
    await tester.pump();
    await tester.pump();

    // El botón desaparece: queda el progreso con cancelar.
    expect(
      find.byKey(const ValueKey('settings_update_download_button')),
      findsNothing,
    );
    expect(find.text('Descargando la actualización… 50%'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('settings_update_progress_bar')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('settings_update_cancel_button')),
      findsOneWidget,
    );

    // Cancelar vuelve a ofrecer la actualización.
    await tester.tap(
      find.byKey(const ValueKey('settings_update_cancel_button')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Descarga cancelada.'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('settings_update_download_button')),
      findsOneWidget,
    );
  });

  testWidgets('error de conexión avisa y deja reintentar', (tester) async {
    service.checkError = DioException(
      requestOptions: RequestOptions(path: '/latest.json'),
      type: DioExceptionType.connectionError,
    );
    await montar(tester);

    await tester.tap(
      find.byKey(const ValueKey('settings_update_check_button')),
    );
    await tester.pumpAndSettle();

    expect(find.text('No se pudo conectar con el servidor'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('settings_update_check_button')),
      findsOneWidget,
    );
  });

  testWidgets('respuesta inesperada del servidor se avisa sin tecnicismos', (
    tester,
  ) async {
    service.checkError = const FormatException(
      'El servidor respondió algo inesperado.',
    );
    await montar(tester);

    await tester.tap(
      find.byKey(const ValueKey('settings_update_check_button')),
    );
    await tester.pumpAndSettle();

    expect(find.text('El servidor respondió algo inesperado.'), findsOneWidget);
  });

  testWidgets('sin APK para la arquitectura del teléfono se avisa', (
    tester,
  ) async {
    service.checkError = const FormatException(
      'El servidor no tiene una versión para este teléfono.',
    );
    await montar(tester);

    await tester.tap(
      find.byKey(const ValueKey('settings_update_check_button')),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('El servidor no tiene una versión para este teléfono.'),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('settings_update_check_button')),
      findsOneWidget,
    );
  });

  testWidgets('descarga lista muestra Instalar y llama al instalador', (
    tester,
  ) async {
    service.checkResult = _check();
    await montar(tester);

    await tester.tap(
      find.byKey(const ValueKey('settings_update_check_button')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('settings_update_download_button')),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('APK descargada'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('settings_update_install_button')),
      findsOneWidget,
    );
    expect(service.installCalls, 1);
  });

  testWidgets('sin permiso de apps desconocidas avisa y deja reintentar', (
    tester,
  ) async {
    service.checkResult = _check();
    service.installResult = false;
    await montar(tester);

    await tester.tap(
      find.byKey(const ValueKey('settings_update_check_button')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('settings_update_download_button')),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Permite instalar apps desconocidas'),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('settings_update_install_button')),
      findsOneWidget,
    );

    service.installResult = true;
    await tester.tap(
      find.byKey(const ValueKey('settings_update_install_button')),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Permite instalar apps desconocidas'),
      findsNothing,
    );
    expect(service.installCalls, 2);
  });

  testWidgets('Acerca de muestra solo el versionName', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: AboutCard(service: service)),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Versión'), findsOneWidget);
    expect(find.text(AppConstants.appVersion), findsOneWidget);
    expect(find.text('${AppConstants.appVersion} (2)'), findsNothing);
    expect(find.text('Buscar actualización'), findsOneWidget);
    expect(find.text(AppConstants.aboutUniversidad), findsOneWidget);
  });

  testWidgets('sin canal nativo la versión queda solo con el nombre', (
    tester,
  ) async {
    // Servicio real: en tests el MethodChannel no existe y se omite el código.
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: AboutCard())),
      ),
    );
    await tester.pump();

    expect(find.text('Versión'), findsOneWidget);
    expect(find.text(AppConstants.appVersion), findsOneWidget);
  });

  Future<UpdateMonitor> montarConMonitor(
    WidgetTester tester, {
    UpdateCheck? chequeoPrevio,
  }) async {
    final monitor = UpdateMonitor(service: service);
    addTearDown(monitor.dispose);
    if (chequeoPrevio != null) monitor.registrar(chequeoPrevio);

    await tester.binding.setSurfaceSize(const Size(600, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: UpdateControl(service: service, monitor: monitor),
          ),
        ),
      ),
    );
    await tester.pump();
    return monitor;
  }

  testWidgets('un chequeo automático disponible ya ofrece actualizar', (
    tester,
  ) async {
    await montarConMonitor(tester, chequeoPrevio: _check());

    expect(find.text('Nueva versión: 0.9.1'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('settings_update_download_button')),
      findsOneWidget,
    );
  });

  testWidgets('un chequeo automático posterior actualiza la tarjeta', (
    tester,
  ) async {
    service.checkResult = _check();
    final monitor = await montarConMonitor(tester);

    await monitor.revisar();
    await tester.pump();

    expect(find.text('Nueva versión: 0.9.1'), findsOneWidget);
  });

  testWidgets('la búsqueda manual comparte el resultado con el monitor', (
    tester,
  ) async {
    service.checkResult = _check();
    final monitor = await montarConMonitor(tester);

    await tester.tap(
      find.byKey(const ValueKey('settings_update_check_button')),
    );
    await tester.pumpAndSettle();

    expect(monitor.actualizacionDisponible?.versionCode, 1103);
  });

  testWidgets('iniciar la descarga silencia el banner', (tester) async {
    final monitor = await montarConMonitor(tester, chequeoPrevio: _check());
    service.checkResult = _check();

    expect(monitor.actualizacionDisponible, isNotNull);

    await tester.tap(
      find.byKey(const ValueKey('settings_update_download_button')),
    );
    await tester.pump();

    expect(monitor.actualizacionDisponible, isNull);
  });
}
