import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:escaner_1/presentation/pages/settings_page.dart';
import 'package:escaner_1/presentation/providers/auth_provider.dart';
import 'package:escaner_1/presentation/providers/persona_provider.dart';
import 'package:escaner_1/presentation/providers/settings_provider.dart';

import '../provider/persona_provider_test.mocks.dart';

class _FakeAuth implements AuthProvider {
  @override
  bool get isAuthenticated => true;

  @override
  String? get username => 'orestesvcv';

  @override
  bool get isLoading => false;

  @override
  bool get isInitializing => false;

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}

  @override
  void dispose() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _montar({double textScale = 1.0, GlobalKey? updateKey}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SettingsProvider>(
        create: (_) => SettingsProvider(),
      ),
      ChangeNotifierProvider<PersonaProvider>(
        create: (_) => PersonaProvider(
          repository: MockPersonaRepository(),
          cacheService: MockPersonaCacheService(),
        ),
      ),
      ChangeNotifierProvider<AuthProvider>.value(value: _FakeAuth()),
    ],
    child: MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(body: SettingsPage(updateKey: updateKey)),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('muestra las secciones del mock y no la tarjeta CUENTA', (
    tester,
  ) async {
    await tester.pumpWidget(_montar());
    await tester.pump();

    expect(find.text('SINCRONIZACIÓN'), findsOneWidget);
    expect(find.text('AL ESCANEAR'), findsOneWidget);
    expect(find.text('CUENTA'), findsNothing);
    expect(find.text('Lista de personas'), findsOneWidget);
    expect(find.text('Sin datos'), findsOneWidget);
    expect(find.text('Estado de base de datos'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('ACCESOS'), 200);
    expect(find.text('ACCESOS'), findsOneWidget);
    expect(find.text('Importar lista de accesos'), findsOneWidget);
    expect(find.textContaining('desde un Excel'), findsOneWidget);
    expect(find.textContaining('JSON'), findsNothing);
    expect(find.byKey(const ValueKey('settings_importar')), findsOneWidget);

    await tester.scrollUntilVisible(find.text('ACERCA DE'), 200);
    expect(find.text('ACERCA DE'), findsOneWidget);
  });

  testWidgets('las píldoras de feedback actualizan el provider', (
    tester,
  ) async {
    await tester.pumpWidget(_montar());
    await tester.pump();

    final settings = Provider.of<SettingsProvider>(
      tester.element(find.byType(SettingsPage)),
      listen: false,
    );

    await tester.tap(find.byKey(const ValueKey('settings_feedback_vibration')));
    await tester.pump();

    expect(settings.scanFeedback, ScanFeedback.vibration);
  });

  testWidgets('las tres opciones de escaneo van en una sola fila', (
    tester,
  ) async {
    await tester.pumpWidget(_montar());
    await tester.pump();

    final centros = [
      'settings_feedback_none',
      'settings_feedback_sound',
      'settings_feedback_vibration',
    ].map((key) => tester.getCenter(find.byKey(ValueKey(key))).dy).toList();

    // Mismo centro vertical: las tres comparten fila, sin importar que una
    // etiqueta ocupe dos líneas.
    expect(centros[0], centros[1]);
    expect(centros[1], centros[2]);
  });

  testWidgets('Acerca de conserva el servidor de actualizaciones (beta)', (
    tester,
  ) async {
    await tester.pumpWidget(_montar());
    await tester.pump();

    await tester.scrollUntilVisible(find.text('Buscar actualización'), 200);

    expect(find.text('(beta)'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('settings_update_advanced_button')),
      findsOneWidget,
    );
    expect(find.text('Buscar actualización'), findsOneWidget);
  });

  testWidgets('la sección de actualización está montada para el banner', (
    tester,
  ) async {
    final updateKey = GlobalKey();
    await tester.pumpWidget(_montar(updateKey: updateKey));
    await tester.pump();

    // El banner global necesita el contexto ya construido para hacer
    // `ensureVisible` sin depender de que la lista lo cree al desplazarse.
    expect(updateKey.currentContext, isNotNull);
    expect(find.text('Buscar actualización'), findsOneWidget);

    await Scrollable.ensureVisible(updateKey.currentContext!);
    await tester.pumpAndSettle();

    expect(find.text('ACERCA DE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('entra a 320 dp con la escala 1.18', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_montar(textScale: 1.18));
    await tester.pump();

    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(find.text('Buscar actualización'), 250);
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
