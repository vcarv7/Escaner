import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';

import 'helpers/harness.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('arranca en el Cajero listo para escanear', (tester) async {
    final harness = await AppHarness.create();
    await harness.pump(tester);

    expect(find.byKey(const ValueKey('nav_cajero')), findsOneWidget);
    expect(find.text('Sin personas'), findsNothing);
    expect(find.text('Sin evento'), findsNothing);
    expect(find.text('Sin puerta'), findsNothing);
    expect(find.text('Sin escaneos de hoy'), findsOneWidget);

    final boton = tester.widget<TextButton>(
      find.byKey(const ValueKey('scan_ABC001')),
    );
    expect(boton.onPressed, isNotNull);
  });

  testWidgets('escanea un solapín del catálogo y lo registra', (tester) async {
    final harness = await AppHarness.create();
    await harness.pump(tester);

    await harness.escanear(tester, 'ABC001');

    expect(harness.scanProvider.records, hasLength(1));
    final registro = harness.scanProvider.records.single;
    expect(registro.code, 'ABC001');
    expect(registro.personaSolapine, 'S001');
    expect(registro.personaNombre, 'Ana Pérez');
    expect(registro.type, ScanType.solapine);
    expect(registro.status, ScanStatus.reserved);
    expect(registro.eventos.single.evento, Evento.almuerzo);
    expect(registro.eventos.single.canal, CanalIngreso.escaneado);
    expect(registro.eventos.single.puerta, '111');

    expect(harness.settings.scanFeedbacks, 1);
    expect(harness.settings.errorFeedbacks, 0);

    // La tarjeta del feed muestra el escaneo recién hecho.
    expect(
      find.byKey(ValueKey('scan_feed_card_${registro.id}')),
      findsOneWidget,
    );
  });

  testWidgets('un segundo escaneo del mismo evento queda denegado', (
    tester,
  ) async {
    final harness = await AppHarness.create();
    await harness.pump(tester);

    await harness.escanear(tester, 'ABC001');
    await harness.escanear(tester, 'ABC001');

    expect(harness.scanProvider.records, hasLength(1));
    final registro = harness.scanProvider.records.single;
    expect(registro.status, ScanStatus.denied);
    expect(
      registro.eventos.map((e) => e.status),
      [ScanStatus.reserved, ScanStatus.denied],
    );
    expect(harness.settings.scanFeedbacks, 1);
    expect(harness.settings.errorFeedbacks, 1);
  });

  testWidgets('un código fuera del catálogo avisa y no registra', (
    tester,
  ) async {
    final harness = await AppHarness.create();
    await harness.pump(tester);

    await harness.escanear(tester, 'ABC999');

    expect(harness.scanProvider.records, isEmpty);
    expect(find.text('Usuario Inactivo'), findsOneWidget);
    expect(harness.settings.errorFeedbacks, 1);
    expect(harness.settings.scanFeedbacks, 0);
  });

  testWidgets('un código inválido muestra el aviso y no registra', (
    tester,
  ) async {
    final harness = await AppHarness.create();
    await harness.pump(tester);

    await harness.escanear(tester, 'XX');

    expect(harness.scanProvider.records, isEmpty);
    expect(find.text('Solapín inválido'), findsOneWidget);
    expect(harness.settings.scanFeedbacks, 0);
  });

  testWidgets('sin catálogo, evento ni puerta bloquea el escaneo', (
    tester,
  ) async {
    final ahora = DateTime.now();
    final harness = await AppHarness.create(
      catalogo: const [],
      now: DateTime(ahora.year, ahora.month, ahora.day, 3),
      seleccionarPuerta: false,
      conPlan: false,
    );
    await harness.pump(tester);

    expect(find.text('Sin personas'), findsOneWidget);
    expect(find.text('Sin evento'), findsOneWidget);
    expect(find.text('Sin puerta'), findsOneWidget);
    expect(find.text('Sin plan'), findsNothing);

    final boton = tester.widget<TextButton>(
      find.byKey(const ValueKey('scan_ABC001')),
    );
    expect(boton.onPressed, isNull);

    await harness.escanear(tester, 'ABC001');
    expect(harness.scanProvider.records, isEmpty);
  });

  testWidgets('el ingreso manual sin catálogo registra el torpedo', (
    tester,
  ) async {
    final harness = await AppHarness.create();
    await harness.pump(tester);

    await harness.agregarManual(tester, 'MAN01', motivo: 'Autorizo');

    expect(harness.scanProvider.records, hasLength(1));
    final registro = harness.scanProvider.records.single;
    expect(registro.personaId, isNull);
    expect(registro.personaNombre, isNull);
    expect(registro.personaSolapine, 'MAN01');
    expect(registro.credencialVisible, 'MAN01');
    expect(registro.eventos.single.canal, CanalIngreso.manual);
    expect(registro.eventos.single.motivo, 'Autorizo');
    expect(registro.status, ScanStatus.reserved);
  });

  testWidgets('el ingreso manual de una persona guarda el solapín público', (
    tester,
  ) async {
    final harness = await AppHarness.create();
    await harness.pump(tester);

    await harness.agregarManual(
      tester,
      'ABC001',
      motivo: 'No base de datos',
    );

    expect(harness.scanProvider.records, hasLength(1));
    final registro = harness.scanProvider.records.single;
    expect(registro.code, 'ABC001');
    expect(registro.personaNombre, 'Ana Pérez');
    expect(registro.personaSolapine, 'S001');
    expect(registro.credencialVisible, 'S001');
    expect(registro.eventos.single.canal, CanalIngreso.manual);
    expect(registro.eventos.single.motivo, 'No base de datos');
  });
}
