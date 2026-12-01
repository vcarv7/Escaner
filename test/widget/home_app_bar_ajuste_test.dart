import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:escaner_1/core/theme/app_typography.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/presentation/providers/evento_provider.dart';
import 'package:escaner_1/presentation/providers/puerta_provider.dart';
import 'package:escaner_1/presentation/widgets/home_app_bar.dart';

/// El AppBar con la tipografía real.
///
/// En `flutter test` la fuente por defecto es de ancho fijo (cada glifo mide
/// lo mismo que el tamaño de letra): "Doble desayuno" mide el doble que en el
/// teléfono, así que un test con esa fuente no dice nada de lo que pasa en el
/// comedor. Estas pruebas cargan el Roboto del SDK y miden de verdad.
void main() {
  const familia = 'RobotoTest';

  /// Ruta del Roboto del SDK de Flutter (cache de material fonts).
  String? robotoDelSdk() {
    var dir = File(Platform.resolvedExecutable).parent;
    for (var i = 0; i < 6; i++) {
      final archivo = File(
        '${dir.path}${Platform.pathSeparator}bin${Platform.pathSeparator}'
        'cache${Platform.pathSeparator}artifacts${Platform.pathSeparator}'
        'material_fonts${Platform.pathSeparator}roboto-bold.ttf',
      );
      if (archivo.existsSync()) return archivo.path;
      dir = dir.parent;
    }
    return null;
  }

  Future<bool> cargarRoboto() async {
    final ruta = robotoDelSdk();
    if (ruta == null) return false;
    final bytes = File(ruta).readAsBytesSync();
    final loader = FontLoader(familia)
      ..addFont(Future.value(bytes.buffer.asByteData()));
    await loader.load();
    return true;
  }

  Future<void> montar(
    WidgetTester tester, {
    required Evento evento,
    required String puerta,
    required Size tamano,
    required TextScaler scaler,
  }) async {
    await tester.binding.setSurfaceSize(tamano);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final eventoProvider = EventoProvider()..seleccionarEvento(evento);
    final puertaProvider = PuertaProvider()..seleccionarPuerta(puerta);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: familia),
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
  }

  /// Ancho natural del texto (sin recortar), con la fuente que se pintó.
  double anchoNatural(WidgetTester tester, String texto) {
    final widget = tester.widget<Text>(find.text(texto));
    final elemento = tester.element(find.text(texto));
    final painter = TextPainter(
      text: TextSpan(
        text: texto,
        style: DefaultTextStyle.of(elemento).style.merge(widget.style),
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(elemento),
    )..layout();
    final ancho = painter.width;
    painter.dispose();
    return ancho;
  }

  testWidgets('con la tipografía real el evento largo entra a 320 dp', (
    tester,
  ) async {
    final hayRoboto = await cargarRoboto();
    if (!hayRoboto) {
      markTestSkipped('El SDK de Flutter no tiene el Roboto del cache.');
      return;
    }

    await montar(
      tester,
      evento: Evento.desayunoDoble,
      puerta: '111',
      tamano: const Size(320, 600),
      scaler: const TextScaler.linear(1.18),
    );

    expect(tester.takeException(), isNull);

    // El texto se achicó (a 320 dp no cabe a 20)…
    final texto = tester.widget<Text>(find.text('Doble desayuno'));
    expect(texto.style!.fontSize, lessThan(AppTypography.title));
    // …hasta el piso de la escala: por debajo ya no se lee.
    expect(texto.style!.fontSize, AppTypography.caption);

    // …pero entra ENTERO: el ancho natural cabe en el hueco que recibió.
    final parrafo = tester.renderObject<RenderParagraph>(
      find.text('Doble desayuno'),
    );
    expect(
      anchoNatural(tester, 'Doble desayuno'),
      lessThanOrEqualTo(parrafo.size.width + 0.5),
    );

    // La puerta cedió ancho para que el nombre del evento quepa entero.
    final puerta = tester.widget<Text>(find.text('111'));
    expect(puerta.style!.fontSize, lessThan(AppTypography.title));

    // Y nada se sale de la pantalla.
    expect(
      tester.getRect(find.byKey(const ValueKey('chip_puerta'))).right,
      lessThanOrEqualTo(320),
    );
    expect(find.text('SIGA'), findsOneWidget);
  });

  testWidgets('con la tipografía real el evento largo entra a 360 dp', (
    tester,
  ) async {
    final hayRoboto = await cargarRoboto();
    if (!hayRoboto) {
      markTestSkipped('El SDK de Flutter no tiene el Roboto del cache.');
      return;
    }

    await montar(
      tester,
      evento: Evento.desayunoDoble,
      puerta: '111',
      tamano: const Size(360, 800),
      scaler: const TextScaler.linear(1.18),
    );

    expect(tester.takeException(), isNull);

    final parrafo = tester.renderObject<RenderParagraph>(
      find.text('Doble desayuno'),
    );
    expect(
      anchoNatural(tester, 'Doble desayuno'),
      lessThanOrEqualTo(parrafo.size.width + 0.5),
    );

    // A 360 dp hay de sobra: ni el evento ni la puerta se tocan.
    expect(
      tester.widget<Text>(find.text('111')).style!.fontSize,
      AppTypography.title,
    );
  });

  testWidgets('con la tipografía real el evento corto no se achica', (
    tester,
  ) async {
    final hayRoboto = await cargarRoboto();
    if (!hayRoboto) {
      markTestSkipped('El SDK de Flutter no tiene el Roboto del cache.');
      return;
    }

    await montar(
      tester,
      evento: Evento.desayuno,
      puerta: '111',
      tamano: const Size(411, 900),
      scaler: const TextScaler.linear(1.18),
    );

    final texto = tester.widget<Text>(find.text('Desayuno'));
    expect(texto.style!.fontSize, AppTypography.title);
    expect(
      tester.widget<Text>(find.text('111')).style!.fontSize,
      AppTypography.title,
    );
  });
}
