import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/filtro_data.dart';

import 'helpers/harness.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('exporta un Excel con una fila por intento y solo solapines '
      'públicos', (tester) async {
    final harness = await AppHarness.create();
    await harness.pump(tester);

    await harness.escanear(tester, 'ABC001');
    await harness.escanear(tester, 'ABC001');
    await harness.agregarManual(tester, 'MAN01', motivo: 'Autorizo');

    await harness.irA(tester, 'nav_reporte');
    await harness.exportar(tester, pdf: false);

    final bytes = harness.exportTarget.bytes;
    expect(bytes, isNotNull);
    expect(harness.exportTarget.fileName, endsWith('.xlsx'));
    expect(harness.exportTarget.sharedPath, isNotNull);
    expect(
      harness.exportTarget.sharedMimeType,
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    );

    final filas = filasExportadas(bytes!);
    expect(
      filas.first.take(11).map(textoCelda).toList(),
      encabezadosEsperados,
    );

    final datos = filas.skip(1).toList();
    expect(datos, hasLength(3));

    final solapines = datos.map((fila) => textoCelda(fila[1])).toList();
    expect(solapines, containsAll(['S001', 'MAN01']));
    // El código de barras privado nunca viaja en el archivo.
    expect(solapines, isNot(contains('ABC001')));

    final estados = datos.map((fila) => textoCelda(fila[9])).toList();
    expect(estados, containsAll(['Acceso', 'Denegado']));

    final origenes = datos.map((fila) => textoCelda(fila[10])).toList();
    expect(origenes, containsAll(['Escaneado', 'Torpedo']));
  });

  testWidgets('exporta el PDF de la hoja de torpedos', (tester) async {
    final harness = await AppHarness.create();
    await harness.pump(tester);

    await harness.escanear(tester, 'ABC001');
    await harness.irA(tester, 'nav_reporte');
    await harness.exportar(tester, pdf: true);

    final bytes = harness.exportTarget.bytes;
    expect(bytes, isNotNull);
    expect(harness.exportTarget.fileName, endsWith('.pdf'));
    expect(harness.exportTarget.sharedMimeType, 'application/pdf');
    expect(
      harness.exportTarget.sharedText,
      contains('torpedos'),
    );
    expect(bytes!.sublist(0, 4), [0x25, 0x50, 0x44, 0x46]);
  });

  testWidgets('sin escaneos el export avisa que no hay solapines', (
    tester,
  ) async {
    final harness = await AppHarness.create();
    await harness.pump(tester);
    await harness.irA(tester, 'nav_reporte');

    await tester.tap(find.byKey(const ValueKey('fab_exportar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('export_excel_option')));
    await tester.pump();

    await harness.esperar(
      tester,
      find.text('No hay Solapines para exportar'),
    );
    expect(harness.exportTarget.bytes, isNull);
  });

  testWidgets('el Reporte aplica el filtro de evento', (tester) async {
    final ahora = DateTime.now();
    final mediodia = DateTime(ahora.year, ahora.month, ahora.day, 12);
    final records = [
      crearRecord(ana, timestamp: mediodia),
      crearRecord(luis, timestamp: mediodia, evento: Evento.comida),
    ];
    final harness = await AppHarness.create(records: records);
    await harness.pump(tester);
    await harness.irA(tester, 'nav_reporte');

    expect(find.text('Ana Pérez'), findsOneWidget);
    expect(find.text('Luis Gómez'), findsOneWidget);

    await harness.settings.setFiltro(
      FiltroData(fecha: ahora, eventos: [Evento.comida]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ana Pérez'), findsNothing);
    expect(find.text('Luis Gómez'), findsOneWidget);
  });
}
