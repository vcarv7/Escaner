import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';

import 'helpers/harness.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('un escaneo sobrevive a un reinicio de la app', (tester) async {
    final harness = await AppHarness.create();
    await harness.pump(tester);

    await harness.escanear(tester, 'ABC001');
    await tester.pump(const Duration(milliseconds: 200));

    expect(harness.store.records, hasLength(1));
    expect(harness.store.records.single.personaSolapine, 'S001');

    // Reinicio: providers nuevos sobre el mismo almacén.
    final reinicio = await AppHarness.create(store: harness.store);
    await reinicio.pump(tester);

    expect(reinicio.scanProvider.isLoading, isFalse);
    expect(reinicio.scanProvider.records, hasLength(1));
    final recuperado = reinicio.scanProvider.records.single;
    expect(recuperado.personaSolapine, 'S001');
    expect(recuperado.personaNombre, 'Ana Pérez');
    expect(
      find.byKey(ValueKey('scan_feed_card_${recuperado.id}')),
      findsOneWidget,
    );
  });

  testWidgets('al arrancar poda los registros de más de 30 días', (
    tester,
  ) async {
    final ahora = DateTime.now();
    final mediodia = DateTime(ahora.year, ahora.month, ahora.day, 12);
    final viejo = ahora.subtract(const Duration(days: 40));
    final store = MemoryScanRecordStore([
      crearRecord(ana, timestamp: viejo),
      crearRecord(luis, timestamp: mediodia),
    ]);

    final harness = await AppHarness.create(store: store);
    await harness.pump(tester);
    await tester.pump(const Duration(milliseconds: 200));

    expect(harness.scanProvider.records, hasLength(1));
    expect(harness.scanProvider.records.single.personaNombre, 'Luis Gómez');

    // La poda también se persiste.
    expect(store.records, hasLength(1));
    expect(store.records.single.personaNombre, 'Luis Gómez');
  });

  testWidgets('poda los intentos viejos y conserva el reciente', (
    tester,
  ) async {
    final ahora = DateTime.now();
    final mediodia = DateTime(ahora.year, ahora.month, ahora.day, 12);
    final viejo = ahora.subtract(const Duration(days: 40));
    final record = crearRecord(
      carmen,
      timestamp: mediodia,
      eventosExtra: [
        EventoScan(
          evento: Evento.almuerzo,
          timestamp: viejo,
          puerta: '111',
        ),
      ],
    );
    final store = MemoryScanRecordStore([record]);

    final harness = await AppHarness.create(store: store);
    await harness.pump(tester);
    await tester.pump(const Duration(milliseconds: 200));

    expect(harness.scanProvider.records, hasLength(1));
    final vigente = harness.scanProvider.records.single;
    expect(vigente.eventos, hasLength(1));
    expect(vigente.eventos.single.timestamp.day, mediodia.day);
    expect(store.records.single.eventos, hasLength(1));
  });
}
