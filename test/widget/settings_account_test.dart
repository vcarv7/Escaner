import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:escaner_1/presentation/pages/login_page.dart';
import 'package:escaner_1/presentation/pages/settings_page.dart';
import 'package:escaner_1/presentation/providers/auth_provider.dart';
import 'package:escaner_1/presentation/providers/persona_provider.dart';
import 'package:escaner_1/presentation/providers/settings_provider.dart';

import '../provider/persona_provider_test.mocks.dart';

/// Stub controlable: la tarjeta de cuenta lee `isAuthenticated` y `username`.
class FakeAuthProvider implements AuthProvider {
  final bool _autenticado;
  final String? _usuario;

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
      ChangeNotifierProvider<SettingsProvider>(
        create: (_) => SettingsProvider(),
      ),
      ChangeNotifierProvider<PersonaProvider>(
        create: (_) => PersonaProvider(
          repository: MockPersonaRepository(),
          cacheService: MockPersonaCacheService(),
        ),
      ),
      ChangeNotifierProvider<AuthProvider>.value(value: auth),
    ],
    child: const MaterialApp(home: Scaffold(body: SettingsPage())),
  );
}

void main() {
  group('tarjeta de cuenta en Ajustes', () {
    testWidgets('sin sesión invita a iniciar sesión, no a cerrarla',
        (tester) async {
      await tester.pumpWidget(_montar(FakeAuthProvider()));

      expect(
          find.byKey(const ValueKey('settings_login_button')), findsOneWidget);
      expect(find.text('Iniciar sesión'), findsOneWidget);
      expect(
          find.byKey(const ValueKey('settings_logout_button')), findsNothing);
      expect(find.text('Cerrar sesión'), findsNothing);
    });

    testWidgets('sin sesión el botón abre el login', (tester) async {
      await tester.pumpWidget(_montar(FakeAuthProvider()));

      await tester.tap(find.byKey(const ValueKey('settings_login_button')));
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets('con sesión muestra el usuario y cerrar sesión',
        (tester) async {
      await tester.pumpWidget(
        _montar(FakeAuthProvider(autenticado: true, usuario: 'orestesvcv')),
      );

      expect(find.text('Sesión iniciada como'), findsOneWidget);
      expect(find.text('orestesvcv'), findsOneWidget);
      expect(
          find.byKey(const ValueKey('settings_logout_button')), findsOneWidget);
      expect(
          find.byKey(const ValueKey('settings_login_button')), findsNothing);
    });

    testWidgets('con sesión sin nombre recuperable solo muestra cerrar sesión',
        (tester) async {
      await tester.pumpWidget(_montar(FakeAuthProvider(autenticado: true)));

      expect(find.text('Sesión iniciada como'), findsNothing);
      expect(
          find.byKey(const ValueKey('settings_logout_button')), findsOneWidget);
      expect(
          find.byKey(const ValueKey('settings_login_button')), findsNothing);
    });
  });
}
