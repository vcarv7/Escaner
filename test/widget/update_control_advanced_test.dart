import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/data/services/app_update_service.dart';
import 'package:escaner_1/presentation/widgets/settings/update_control.dart';

/// Servicio falso: guarda la URL en memoria y evita red/canal nativo.
class _FakeService extends AppUpdateService {
  String? saved;
  int checkCalls = 0;

  @override
  Future<String> getBaseUrl() async => saved ?? AppUpdateService.serverBaseUrl;

  @override
  Future<bool> isCustomBaseUrl() async =>
      saved != null && saved != AppUpdateService.serverBaseUrl;

  @override
  Future<void> setBaseUrl(String value) async {
    // Igual que el servicio real: sin barras finales.
    saved = AppUpdateService.normalizeBaseUrl(value);
  }

  @override
  Future<void> clearBaseUrl() async {
    saved = null;
  }

  @override
  Future<InstalledVersion> installedVersion() async =>
      const InstalledVersion(versionCode: 1110, versionName: '0.9.14');

  @override
  Future<UpdateCheck> check({String? baseUrl}) async {
    checkCalls++;
    return const UpdateCheck(
      manifest: UpdateManifest(
        versionCode: 1111,
        versionName: '0.9.15',
        files: {
          'armeabi-v7a': UpdateApk(
            file: 'siga-armeabi-v7a.apk',
            versionCode: 1111,
          ),
        },
        notes: '',
      ),
      installed: InstalledVersion(versionCode: 1110, versionName: '0.9.14'),
      versionCode: 1111,
      available: false,
      apkUrl: 'http://servidor/siga-armeabi-v7a.apk',
    );
  }
}

void main() {
  late _FakeService service;

  setUp(() => service = _FakeService());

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
    await tester.pumpAndSettle();
  }

  Badge badge(WidgetTester tester) => tester.widget<Badge>(
    find.byKey(const ValueKey('settings_update_custom_badge')),
  );

  String urlEnCampo(WidgetTester tester) => tester
      .widget<TextField>(find.byKey(const ValueKey('settings_update_url_field')))
      .controller!
      .text;

  testWidgets('el panel del servidor arranca cerrado', (tester) async {
    await montar(tester);

    expect(
      find.byKey(const ValueKey('settings_update_advanced_button')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('settings_update_url_field')),
      findsNothing,
    );
    expect(badge(tester).isLabelVisible, isFalse);
  });

  testWidgets('el botón despliega el servidor oficial', (tester) async {
    await montar(tester);

    await tester.tap(
      find.byKey(const ValueKey('settings_update_advanced_button')),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('settings_update_url_field')),
      findsOneWidget,
    );
    expect(urlEnCampo(tester), AppUpdateService.serverBaseUrl);
  });

  testWidgets('una URL sin esquema no se guarda ni se consulta', (
    tester,
  ) async {
    await montar(tester);
    await tester.tap(
      find.byKey(const ValueKey('settings_update_advanced_button')),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('settings_update_url_field')),
      '10.11.6.253:8090',
    );
    await tester.tap(
      find.byKey(const ValueKey('settings_update_check_button')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Debe empezar por http:// o https://'), findsOneWidget);
    expect(service.saved, isNull);
    expect(service.checkCalls, 0);
  });

  testWidgets('una URL propia se guarda y marca el icono', (tester) async {
    await montar(tester);
    await tester.tap(
      find.byKey(const ValueKey('settings_update_advanced_button')),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('settings_update_url_field')),
      'http://192.168.1.50:8090/',
    );
    await tester.tap(
      find.byKey(const ValueKey('settings_update_check_button')),
    );
    await tester.pumpAndSettle();

    expect(service.saved, 'http://192.168.1.50:8090');
    expect(service.checkCalls, 1);
    expect(badge(tester).isLabelVisible, isTrue);
  });

  testWidgets('Restablecer vuelve al servidor oficial', (tester) async {
    service.saved = 'http://192.168.1.50:8090';
    await montar(tester);
    await tester.tap(
      find.byKey(const ValueKey('settings_update_advanced_button')),
    );
    await tester.pumpAndSettle();
    expect(badge(tester).isLabelVisible, isTrue);

    await tester.tap(
      find.byKey(const ValueKey('settings_update_reset_button')),
    );
    await tester.pumpAndSettle();

    expect(service.saved, isNull);
    expect(urlEnCampo(tester), AppUpdateService.serverBaseUrl);
    expect(badge(tester).isLabelVisible, isFalse);
  });

  testWidgets('cerrar el panel descarta lo tecleado', (tester) async {
    await montar(tester);
    final abrir = find.byKey(const ValueKey('settings_update_advanced_button'));

    await tester.tap(abrir);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('settings_update_url_field')),
      'http://otra:8090',
    );

    await tester.tap(abrir);
    await tester.pumpAndSettle();
    await tester.tap(abrir);
    await tester.pumpAndSettle();

    expect(urlEnCampo(tester), AppUpdateService.serverBaseUrl);
    expect(service.saved, isNull);
  });
}
