import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:escaner_1/core/constants/app_constants.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/presentation/pages/login_page.dart';
import 'package:escaner_1/presentation/providers/auth_provider.dart';
import 'package:escaner_1/presentation/widgets/home_app_bar.dart';
import 'package:escaner_1/presentation/widgets/home_nav_bar.dart';
import 'package:escaner_1/presentation/providers/evento_provider.dart';
import 'package:escaner_1/presentation/providers/puerta_provider.dart';
import 'package:escaner_1/presentation/providers/settings_provider.dart';

/// Stub mínimo: LoginPage solo lee `isLoading` al construir. `Mock` no sirve
/// porque `noSuchMethod` devuelve null y `isLoading` es bool no-nullable.
class FakeAuthProvider implements AuthProvider {
  @override
  bool get isLoading => false;

  @override
  bool get isAuthenticated => false;

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}

  @override
  void dispose() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Verifica el nombre de la app y los textos que ve el operador.
///
/// El manifest y el build.gradle no pueden usar constantes Dart, así que el
/// nombre de esos archivos se comprueba leyendo el disco. Así, si alguien
/// renombra la app en un lado y no en el otro, falla el test en vez de llegar
/// una APK con dos nombres distintos.
void main() {
  group('nombre de la app', () {
    test('la constante es solo SIGA', () {
      expect(AppConstants.appName, 'SIGA');
    });

    test('android:label del manifest coincide con appName', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml');
      expect(
        manifest.existsSync(),
        isTrue,
        reason: 'falta AndroidManifest.xml',
      );

      final match = RegExp(
        r'android:label="([^"]+)"',
      ).firstMatch(manifest.readAsStringSync());
      expect(match, isNotNull, reason: 'el manifest no declara android:label');
      expect(match!.group(1), AppConstants.appName);
    });

    test('el nombre del APK se genera como SIGA-<buildType>', () {
      final gradle = File('android/app/build.gradle.kts');
      expect(gradle.existsSync(), isTrue, reason: 'falta build.gradle.kts');

      // r'' evita interpolar ${...} del test al construir el patrón.
      const patron = r'"SIGA-${buildType.name}.apk"';
      expect(gradle.readAsStringSync(), contains(patron));
    });

    testWidgets('el título del login usa appName', (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: FakeAuthProvider(),
          child: const MaterialApp(home: LoginPage()),
        ),
      );
      await tester.pump();

      expect(find.text(AppConstants.appName), findsOneWidget);
    });

    testWidgets('el login muestra el logo de la app', (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: FakeAuthProvider(),
          child: const MaterialApp(home: LoginPage()),
        ),
      );
      await tester.pump();

      final imagen = tester.widget<Image>(find.byType(Image));
      expect(imagen.semanticLabel, 'SIGA');
      expect(find.byIcon(Icons.qr_code_scanner_rounded), findsNothing);
    });

    test('las constantes de marca son las institucionales', () {
      expect(
        AppConstants.universidad,
        'Universidad de las Ciencias Informáticas.',
      );
      expect(
        AppConstants.copyright,
        'XABAL. SIGA Todos los derechos reservados.',
      );
      expect(
        AppConstants.desarrolladoPor,
        'Producto desarrollado por: Dirección de Informatización',
      );
    });

    testWidgets('el login muestra la marca institucional', (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: FakeAuthProvider(),
          child: const MaterialApp(home: LoginPage()),
        ),
      );
      await tester.pump();

      expect(find.text(AppConstants.universidad), findsOneWidget);
      expect(find.text(AppConstants.copyright), findsOneWidget);
      expect(find.text(AppConstants.desarrolladoPor), findsOneWidget);
    });

    testWidgets('el AppBar muestra la marca y no el botón de login', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => EventoProvider()),
              ChangeNotifierProvider(create: (_) => SettingsProvider()),
              ChangeNotifierProvider(create: (_) => PuertaProvider()),
              ChangeNotifierProvider<AuthProvider>.value(
                value: FakeAuthProvider(),
              ),
            ],
            child: Scaffold(appBar: const HomeAppBar()),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('SIGA'), findsOneWidget);
      expect(find.byKey(const ValueKey('app_brand_logo')), findsOneWidget);
      expect(find.text('Escáner'), findsNothing);
      // El login vive en el menú de cuenta que Configuración agrega al AppBar.
      expect(find.byKey(const ValueKey('session_avatar')), findsNothing);
    });

    testWidgets('con evento y puerta el AppBar los muestra junto a SIGA', (
      tester,
    ) async {
      final eventoProvider = EventoProvider()
        ..seleccionarEvento(Evento.desayuno);
      final puertaProvider = PuertaProvider()..seleccionarPuerta('111');

      await tester.pumpWidget(
        MaterialApp(
          home: MultiProvider(
            providers: [
              ChangeNotifierProvider<EventoProvider>.value(
                value: eventoProvider,
              ),
              ChangeNotifierProvider(create: (_) => SettingsProvider()),
              ChangeNotifierProvider<PuertaProvider>.value(
                value: puertaProvider,
              ),
              ChangeNotifierProvider<AuthProvider>.value(
                value: FakeAuthProvider(),
              ),
            ],
            child: Scaffold(appBar: const HomeAppBar(showContext: true)),
          ),
        ),
      );
      await tester.pump();

      // La marca se queda con el texto: el ancho lo saca el chip del evento.
      expect(find.text('SIGA'), findsOneWidget);
      expect(find.byKey(const ValueKey('app_brand_logo')), findsOneWidget);
      // Ya hay selección: los íconos de affordance no ocupan ancho.
      expect(find.byIcon(Icons.restaurant), findsNothing);
      expect(find.byIcon(Icons.door_front_door), findsNothing);
      // Los chips muestran la selección concreta del operador.
      expect(find.text('Desayuno'), findsOneWidget);
      expect(find.text('111'), findsOneWidget);
      expect(tester.widget<AppBar>(find.byType(AppBar)).centerTitle, isFalse);
    });

    testWidgets('los chips de evento y puerta entran en una pantalla angosta', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final eventoProvider = EventoProvider()
        ..seleccionarEvento(Evento.desayunoDoble);
      final puertaProvider = PuertaProvider()..seleccionarPuerta('111');

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            // Misma escala real de la app (1.18) para que el texto sea más
            // largo que con la escala por defecto.
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.18)),
            child: child!,
          ),
          home: MultiProvider(
            providers: [
              ChangeNotifierProvider<EventoProvider>.value(
                value: eventoProvider,
              ),
              ChangeNotifierProvider(create: (_) => SettingsProvider()),
              ChangeNotifierProvider<PuertaProvider>.value(
                value: puertaProvider,
              ),
              ChangeNotifierProvider<AuthProvider>.value(
                value: FakeAuthProvider(),
              ),
            ],
            child: Scaffold(appBar: const HomeAppBar(showContext: true)),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('SIGA'), findsOneWidget);
      expect(find.byIcon(Icons.restaurant), findsNothing);
      expect(find.byIcon(Icons.door_front_door), findsNothing);
      expect(find.text('Doble desayuno'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'la barra base muestra SIGA a la izquierda y sin botón de cuenta',
      (tester) async {
        final eventoProvider = EventoProvider()
          ..seleccionarEvento(Evento.desayuno);
        final puertaProvider = PuertaProvider()..seleccionarPuerta('111');

        await tester.pumpWidget(
          MaterialApp(
            home: MultiProvider(
              providers: [
                ChangeNotifierProvider<EventoProvider>.value(
                  value: eventoProvider,
                ),
                ChangeNotifierProvider(create: (_) => SettingsProvider()),
                ChangeNotifierProvider<PuertaProvider>.value(
                  value: puertaProvider,
                ),
                ChangeNotifierProvider<AuthProvider>.value(
                  value: FakeAuthProvider(),
                ),
              ],
              child: Scaffold(appBar: const HomeAppBar()),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('SIGA'), findsOneWidget);
        expect(find.text('Desayuno'), findsNothing);
        expect(find.text('111'), findsNothing);
        expect(find.byKey(const ValueKey('session_avatar')), findsNothing);
        expect(tester.widget<AppBar>(find.byType(AppBar)).centerTitle, isFalse);
      },
    );

    testWidgets('el AppBar muestra las acciones extra de la página', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => EventoProvider()),
              ChangeNotifierProvider(create: (_) => SettingsProvider()),
              ChangeNotifierProvider(create: (_) => PuertaProvider()),
              ChangeNotifierProvider<AuthProvider>.value(
                value: FakeAuthProvider(),
              ),
            ],
            child: Scaffold(
              appBar: HomeAppBar(
                extraActions: const [
                  Icon(Icons.calendar_today),
                  Icon(Icons.restaurant),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byIcon(Icons.calendar_today), findsOneWidget);
      expect(find.byIcon(Icons.restaurant), findsOneWidget);
    });

    testWidgets('la navegación muestra Cajero y no Scans', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: HomeNavBar(
              selectedIndex: 0,
              onDestinationSelected: (_) {},
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Cajero'), findsOneWidget);
      expect(find.text('Reporte'), findsOneWidget);
      expect(find.text('Configuración'), findsOneWidget);
      expect(find.text('Scans'), findsNothing);
    });

    testWidgets('Configuración entra completa en el nav a 320 dp', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.18)),
            child: child!,
          ),
          home: Scaffold(
            bottomNavigationBar: HomeNavBar(
              selectedIndex: 2,
              onDestinationSelected: (_) {},
            ),
          ),
        ),
      );
      await tester.pump();

      final etiqueta = tester.renderObject<RenderParagraph>(
        find.text('Configuración'),
      );
      expect(etiqueta.didExceedMaxLines, isFalse);
    });
  });

  group('versión de la app', () {
    test('appVersion coincide con la versión de pubspec.yaml', () {
      final pubspec = File('pubspec.yaml');
      expect(pubspec.existsSync(), isTrue, reason: 'falta pubspec.yaml');

      final match = RegExp(
        r'^version:\s*(\S+)',
        multiLine: true,
      ).firstMatch(pubspec.readAsStringSync());
      expect(match, isNotNull, reason: 'pubspec.yaml no declara version:');

      // pubspec usa `0.8.5+1`: nombre antes del `+`, build después. El nombre
      // es lo que Android reporta como versionName y lo que se muestra al
      // operador, así que es lo que debe estar en la constante.
      final nombre = match!.group(1)!.split('+').first;
      expect(AppConstants.appVersion, nombre);
    });
  });

  group('mensajes al operador sin la palabra catálogo', () {
    test('el aviso de falta de Personas no menciona catálogo', () {
      expect(
        AppConstants.sinPersonasMensaje,
        'Sin Personas, sincroniza primero',
      );
      expect(
        AppConstants.sinPersonasMensaje.toLowerCase(),
        isNot(contains('cat')),
      );
    });
  });
}
