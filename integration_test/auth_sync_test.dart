import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:escaner_1/core/errors/app_exception.dart';

import 'helpers/harness.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('el login sincroniza el catálogo automáticamente', (
    tester,
  ) async {
    final harness = await AppHarness.create(
      catalogo: const [],
      catalogoSync: catalogoBase,
    );
    await harness.pump(tester);

    expect(harness.personaProvider.hasPersonas, isFalse);
    expect(find.text('Sin personas'), findsOneWidget);

    await tester.tap(find.text('Sin personas'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('login_usuario')), findsOneWidget);

    await harness.llenarLogin(tester);
    await harness.esperarQue(
      tester,
      () => harness.personaProvider.hasPersonas,
      descripcion: 'la sincronización automática',
    );

    expect(harness.authProvider.isAuthenticated, isTrue);
    expect(harness.authProvider.username, 'operador');
    expect(harness.repository.syncCalls, 1);
    expect(harness.personaProvider.personas, hasLength(3));
    expect(find.text('Sincronización'), findsOneWidget);
  });

  testWidgets('un login rechazado avisa y no autentica', (tester) async {
    final harness = await AppHarness.create(
      catalogo: const [],
      catalogoSync: catalogoBase,
    );
    harness.authApi.loginError = const AppException(
      type: AppErrorType.unauthorized,
      message: 'Credenciales inválidas',
      statusCode: 401,
      backendDetail: 'No active account found with the given credentials',
    );

    await harness.pump(tester);
    await tester.tap(find.text('Sin personas'));
    await tester.pumpAndSettle();

    await harness.llenarLogin(tester);
    await harness.esperar(
      tester,
      find.text('Usuario o contraseña incorrectos'),
    );

    expect(harness.authProvider.isAuthenticated, isFalse);
    expect(harness.personaProvider.hasPersonas, isFalse);
    expect(harness.repository.syncCalls, 0);
    // Sigue en el login para reintentar.
    expect(find.byKey(const ValueKey('login_submit')), findsOneWidget);
  });

  testWidgets('cerrar sesión conserva el catálogo para seguir escaneando', (
    tester,
  ) async {
    final harness = await AppHarness.create();
    await harness.pump(tester);
    expect(harness.personaProvider.hasPersonas, isTrue);

    await harness.abrirLoginDesdeMenu(tester);
    await harness.llenarLogin(tester);
    await harness.esperarQue(
      tester,
      () =>
          harness.authProvider.isAuthenticated &&
          !harness.personaProvider.isSyncing,
      descripcion: 'el login y la sincronización',
    );
    expect(harness.authProvider.isAuthenticated, isTrue);

    await harness.cerrarSesion(tester);

    expect(harness.authProvider.isAuthenticated, isFalse);
    expect(harness.authProvider.username, isNull);
    expect(harness.personaProvider.hasPersonas, isTrue);
    expect(harness.personaProvider.personas, hasLength(3));
    expect(find.text('Sesión cerrada correctamente'), findsOneWidget);
  });
}
