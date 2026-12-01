import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:escaner_1/presentation/pages/login_page.dart';
import 'package:escaner_1/presentation/providers/auth_provider.dart';
import 'package:escaner_1/presentation/providers/persona_provider.dart';
import 'package:escaner_1/presentation/widgets/session/session_menu_button.dart';

import '../provider/persona_provider_test.mocks.dart';

/// Stub controlable: el menú lee `isAuthenticated` y `username`, y el logout
/// deja una marca para verificar que se ejecutó.
class FakeAuthProvider implements AuthProvider {
  final bool _autenticado;
  final String? _usuario;
  bool loggedOut = false;

  FakeAuthProvider({bool autenticado = false, String? usuario})
    : _autenticado = autenticado,
      _usuario = usuario;

  @override
  bool get isAuthenticated => _autenticado;

  @override
  String? get username => _usuario;

  @override
  bool get isLoading => false;

  @override
  bool get isInitializing => false;

  @override
  Future<void> logout() async {
    loggedOut = true;
  }

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}

  @override
  void dispose() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _montar(AuthProvider auth) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<PersonaProvider>(
        create: (_) => PersonaProvider(
          repository: MockPersonaRepository(),
          cacheService: MockPersonaCacheService(),
        ),
      ),
      ChangeNotifierProvider<AuthProvider>.value(value: auth),
    ],
    child: const MaterialApp(
      home: Scaffold(
        appBar: null,
        body: Align(alignment: Alignment.topRight, child: SessionMenuButton()),
      ),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('menú de cuenta en el AppBar', () {
    testWidgets('sin sesión muestra Iniciar Sesión y abre el login', (
      tester,
    ) async {
      await tester.pumpWidget(_montar(FakeAuthProvider()));

      await tester.tap(find.byKey(const ValueKey('session_avatar')));
      await tester.pumpAndSettle();

      expect(find.text('Iniciar Sesión'), findsOneWidget);
      expect(find.text('Operador SIGA'), findsNothing);
      expect(find.byKey(const ValueKey('session_logout_item')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('session_login_item')));
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets('con sesión muestra Operador SIGA, usuario y cerrar sesión', (
      tester,
    ) async {
      final auth = FakeAuthProvider(autenticado: true, usuario: 'orestesvcv');
      await tester.pumpWidget(_montar(auth));

      await tester.tap(find.byKey(const ValueKey('session_avatar')));
      await tester.pumpAndSettle();

      expect(find.text('Operador SIGA'), findsOneWidget);
      expect(find.text('orestesvcv'), findsOneWidget);
      expect(find.text('Cerrar sesión'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('session_logout_item')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('logout_dialog')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('logout_dialog_confirm')));
      await tester.pumpAndSettle();

      expect(auth.loggedOut, isTrue);
    });

    testWidgets('con sesión sin nombre de usuario muestra Sesión iniciada', (
      tester,
    ) async {
      await tester.pumpWidget(_montar(FakeAuthProvider(autenticado: true)));

      await tester.tap(find.byKey(const ValueKey('session_avatar')));
      await tester.pumpAndSettle();

      expect(find.text('Operador SIGA'), findsOneWidget);
      expect(find.text('Sesión iniciada'), findsOneWidget);
      expect(find.byKey(const ValueKey('session_logout_item')), findsOneWidget);
    });
  });
}
