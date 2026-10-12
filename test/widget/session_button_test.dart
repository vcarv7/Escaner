import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:escaner_1/presentation/pages/login_page.dart';
import 'package:escaner_1/presentation/providers/auth_provider.dart';
import 'package:escaner_1/presentation/widgets/session_button.dart';

/// Stub controlable: `SessionButton` solo lee `isAuthenticated` y `username`
/// (y `isLoading` al construir la LoginPage que se abre al tocar).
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
  return ChangeNotifierProvider<AuthProvider>.value(
    value: auth,
    child: MaterialApp(
      home: Scaffold(
        appBar: AppBar(leading: const SessionButton()),
      ),
    ),
  );
}

void main() {
  group('SessionButton', () {
    testWidgets('sin sesión muestra el acceso al login', (tester) async {
      await tester.pumpWidget(_montar(FakeAuthProvider()));

      expect(
          find.byKey(const ValueKey('session_login_button')), findsOneWidget);
      expect(find.byIcon(Icons.login_rounded), findsOneWidget);
      expect(find.byKey(const ValueKey('session_avatar')), findsNothing);
    });

    testWidgets('con sesión muestra la inicial del operador', (tester) async {
      await tester.pumpWidget(
        _montar(FakeAuthProvider(autenticado: true, usuario: 'victor')),
      );

      expect(find.byKey(const ValueKey('session_avatar')), findsOneWidget);
      expect(find.text('V'), findsOneWidget);
      expect(find.byIcon(Icons.login_rounded), findsNothing);
    });

    testWidgets('con sesión sin nombre recuperable cae al ícono de persona',
        (tester) async {
      await tester.pumpWidget(_montar(FakeAuthProvider(autenticado: true)));

      expect(find.byKey(const ValueKey('session_avatar')), findsOneWidget);
      expect(find.byIcon(Icons.person), findsOneWidget);
      expect(find.byIcon(Icons.login_rounded), findsNothing);
    });

    testWidgets('sin sesión el tap abre el login', (tester) async {
      await tester.pumpWidget(_montar(FakeAuthProvider()));

      await tester.tap(find.byKey(const ValueKey('session_login_button')));
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets('con sesión el tap reabre el login', (tester) async {
      await tester.pumpWidget(
        _montar(FakeAuthProvider(autenticado: true, usuario: 'victor')),
      );

      await tester.tap(find.byKey(const ValueKey('session_avatar')));
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
    });
  });
}
