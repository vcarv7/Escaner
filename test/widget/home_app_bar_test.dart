import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:escaner_1/core/theme/app_typography.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/presentation/providers/evento_provider.dart';
import 'package:escaner_1/presentation/providers/puerta_provider.dart';
import 'package:escaner_1/presentation/widgets/home_app_bar.dart';

void main() {
  Future<void> montar(
    WidgetTester tester, {
    Evento? evento,
    String? puerta,
    bool showContext = true,
  }) async {
    final eventoProvider = EventoProvider();
    if (evento != null) eventoProvider.seleccionarEvento(evento);
    final puertaProvider = PuertaProvider();
    if (puerta != null) puertaProvider.seleccionarPuerta(puerta);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<EventoProvider>.value(value: eventoProvider),
          ChangeNotifierProvider<PuertaProvider>.value(value: puertaProvider),
        ],
        child: MaterialApp(
          home: Scaffold(appBar: HomeAppBar(showContext: showContext)),
        ),
      ),
    );
    await tester.pump();
  }

  Material materialDe(WidgetTester tester, String clave) {
    return tester.widget<Material>(
      find
          .descendant(
            of: find.byKey(ValueKey(clave)),
            matching: find.byType(Material),
          )
          .first,
    );
  }

  testWidgets('la marca va a la izquierda y muestra el contexto', (
    tester,
  ) async {
    await montar(tester, evento: Evento.almuerzo, puerta: '111');

    expect(tester.widget<AppBar>(find.byType(AppBar)).centerTitle, isFalse);
    expect(find.text('SIGA'), findsOneWidget);
    expect(find.byKey(const ValueKey('app_brand_logo')), findsOneWidget);
    expect(find.text('Almuerzo'), findsOneWidget);
    expect(find.text('111'), findsOneWidget);
  });

  testWidgets('evento y puerta son acciones planas del AppBar', (
    tester,
  ) async {
    await montar(tester, evento: Evento.almuerzo, puerta: '111');

    expect(materialDe(tester, 'chip_evento').color, Colors.transparent);
    expect(materialDe(tester, 'chip_puerta').color, Colors.transparent);
  });

  testWidgets('al elegir evento y puerta los íconos desaparecen', (
    tester,
  ) async {
    await montar(tester, evento: Evento.almuerzo, puerta: '111');

    // Sin íconos el texto del evento y de la puerta caben sin deslizar.
    expect(find.byIcon(Icons.restaurant), findsNothing);
    expect(find.byIcon(Icons.door_front_door), findsNothing);
  });

  testWidgets('sin selección los chips muestran su ícono de 28 dp', (
    tester,
  ) async {
    await montar(tester);

    expect(tester.widget<Icon>(find.byIcon(Icons.restaurant)).size, 28);
    expect(tester.widget<Icon>(find.byIcon(Icons.door_front_door)).size, 28);
    expect(find.text('Evento'), findsOneWidget);
  });

  testWidgets('los chips tienen objetivo táctil de al menos 44 dp', (
    tester,
  ) async {
    await montar(tester, evento: Evento.almuerzo, puerta: '111');

    expect(
      tester.getSize(find.byKey(const ValueKey('chip_evento'))).height,
      greaterThanOrEqualTo(44),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('chip_puerta'))).height,
      greaterThanOrEqualTo(44),
    );
  });

  testWidgets('sin contexto solo queda la marca (pestañas Reporte/Configuración)', (
    tester,
  ) async {
    await montar(
      tester,
      evento: Evento.almuerzo,
      puerta: '111',
      showContext: false,
    );

    expect(find.text('SIGA'), findsOneWidget);
    expect(find.byKey(const ValueKey('chip_evento')), findsNothing);
    expect(find.byKey(const ValueKey('chip_puerta')), findsNothing);
  });

  testWidgets('entra en una pantalla angosta con la escala de la app', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final eventoProvider = EventoProvider()
      ..seleccionarEvento(Evento.desayunoDoble);
    final puertaProvider = PuertaProvider()..seleccionarPuerta('111');

    await tester.pumpWidget(
      MaterialApp(
        // Misma escala real de la app (1.18) sobre la pantalla angosta.
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.18)),
          child: child!,
        ),
        home: MultiProvider(
          providers: [
            ChangeNotifierProvider<EventoProvider>.value(value: eventoProvider),
            ChangeNotifierProvider<PuertaProvider>.value(value: puertaProvider),
          ],
          child: const Scaffold(appBar: HomeAppBar(showContext: true)),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('chip_evento')), findsOneWidget);
    // Ya no hay desplazamiento horizontal: los dos chips caben en 320 dp.
    expect(
      find.descendant(
        of: find.byType(HomeAppBar),
        matching: find.byType(SingleChildScrollView),
      ),
      findsNothing,
    );
    expect(
      tester.getRect(find.byKey(const ValueKey('chip_puerta'))).right,
      lessThanOrEqualTo(320),
    );
  });

  group('el texto del evento se ajusta al ancho', () {
    /// Ancho que ocupa el texto tal como se pinta (sin recortar).
    double anchoPintado(Text texto, TextScaler scaler) {
      final painter = TextPainter(
        text: TextSpan(text: texto.data, style: texto.style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      final ancho = painter.width;
      painter.dispose();
      return ancho;
    }

    testWidgets('con un evento corto el texto se queda a 20', (tester) async {
      await montar(tester, evento: Evento.desayuno, puerta: '111');

      final texto = tester.widget<Text>(find.text('Desayuno'));
      expect(texto.style!.fontSize, AppTypography.title);
    });

    testWidgets('con un evento largo el texto entra entero si hay ancho', (
      tester,
    ) async {
      await montar(tester, evento: Evento.desayunoDoble, puerta: '111');

      final texto = tester.widget<Text>(find.text('Doble desayuno'));
      expect(texto.style!.fontSize, AppTypography.title);

      // El texto entra entero: el párrafo no se recorta con puntos
      // suspensivos (el ancho natural cabe en el hueco que recibió).
      final parrafo = tester.renderObject<RenderParagraph>(
        find.text('Doble desayuno'),
      );
      expect(
        anchoPintado(texto, TextScaler.noScaling),
        lessThanOrEqualTo(parrafo.size.width + 0.5),
      );
    });

    testWidgets('en una pantalla angosta el texto baja hasta el mínimo', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 600));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final eventoProvider = EventoProvider()
        ..seleccionarEvento(Evento.desayunoDoble);
      final puertaProvider = PuertaProvider()..seleccionarPuerta('111');
      const scaler = TextScaler.linear(1.18);

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: scaler),
            child: child!,
          ),
          home: MultiProvider(
            providers: [
              ChangeNotifierProvider<EventoProvider>.value(value: eventoProvider),
              ChangeNotifierProvider<PuertaProvider>.value(value: puertaProvider),
            ],
            child: const Scaffold(appBar: HomeAppBar(showContext: true)),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      // SIGA se queda: el ancho lo saca el texto, no la marca.
      expect(find.text('SIGA'), findsOneWidget);

      // El texto se achica hasta el piso de la escala (12): por debajo ya no
      // se lee.
      final texto = tester.widget<Text>(find.text('Doble desayuno'));
      expect(texto.style!.fontSize, AppTypography.caption);

      // El número de puerta cede ancho antes que dejar el evento a medias.
      final puerta = tester.widget<Text>(find.text('111'));
      expect(puerta.style!.fontSize, lessThanOrEqualTo(AppTypography.title));

      // Y nada se sale de la pantalla: no hay desplazamiento.
      expect(
        tester.getRect(find.byKey(const ValueKey('chip_puerta'))).right,
        lessThanOrEqualTo(320),
      );
    });
  });
}
