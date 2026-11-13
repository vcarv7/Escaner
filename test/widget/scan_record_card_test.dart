import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';
import 'package:escaner_1/presentation/widgets/scan_item/scan_record_card.dart';

void main() {
  testWidgets('muestra solo el último evento, no el acumulado del día', (
    tester,
  ) async {
    final record = ScanRecord(
      id: '1',
      code: 'ABC123',
      type: ScanType.solapine,
      scannedAt: DateTime(2026, 10, 9, 8),
      personaNombre: 'Juan Perez',
      personaSolapine: '9999',
      eventos: [
        EventoScan(
          evento: Evento.desayuno,
          timestamp: DateTime(2026, 10, 9, 8),
        ),
        EventoScan(
          evento: Evento.almuerzo,
          timestamp: DateTime(2026, 10, 9, 12),
          puerta: '111',
        ),
      ],
      status: ScanStatus.reserved,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ScanRecordCard(record: record)),
      ),
    );

    expect(find.text('Almuerzo'), findsOneWidget);
    expect(find.text('Desayuno'), findsNothing);
    expect(find.text('Acceso Exitoso'), findsOneWidget);
  });

  testWidgets('sin eventos no desborda', (tester) async {
    final record = ScanRecord(
      id: '2',
      code: 'XYZ789',
      type: ScanType.solapine,
      scannedAt: DateTime(2026, 10, 9, 8),
      personaNombre: 'Ana Lopez',
      personaSolapine: '8888',
      eventos: const [],
      status: ScanStatus.reserved,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ScanRecordCard(record: record)),
      ),
    );

    expect(find.text('Ana Lopez'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sin filtro: el denegado del día se lista sin chip', (
    tester,
  ) async {
    final record = ScanRecord(
      id: '3',
      code: 'ABC001',
      type: ScanType.solapine,
      scannedAt: DateTime(2026, 10, 9, 8),
      personaNombre: 'Pedro',
      personaSolapine: '1234',
      eventos: [
        EventoScan(
          evento: Evento.desayuno,
          timestamp: DateTime(2026, 10, 9, 8),
        ),
        EventoScan(
          evento: Evento.desayuno,
          timestamp: DateTime(2026, 10, 9, 8, 5),
          status: ScanStatus.denied,
        ),
        EventoScan(
          evento: Evento.desayunoDoble,
          timestamp: DateTime(2026, 10, 9, 8, 30),
        ),
      ],
      status: ScanStatus.reserved,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ScanRecordCard(record: record)),
      ),
    );

    expect(find.text('Desayuno'), findsOneWidget);
    expect(find.text('Doble desayuno'), findsOneWidget);
    expect(find.text('Acceso Exitoso'), findsOneWidget);
    // El contador chiquito ya no existe.
    expect(find.textContaining('Denegado ×'), findsNothing);
  });

  testWidgets('dos denegados muestran ×2 en el badge grande', (tester) async {
    final record = ScanRecord(
      id: '4',
      code: 'ABC001',
      type: ScanType.solapine,
      scannedAt: DateTime(2026, 10, 9, 8),
      personaNombre: 'Pedro',
      personaSolapine: '1234',
      eventos: [
        EventoScan(
          evento: Evento.desayuno,
          timestamp: DateTime(2026, 10, 9, 8),
        ),
        EventoScan(
          evento: Evento.desayuno,
          timestamp: DateTime(2026, 10, 9, 8, 5),
          status: ScanStatus.denied,
        ),
        EventoScan(
          evento: Evento.desayuno,
          timestamp: DateTime(2026, 10, 9, 8, 9),
          status: ScanStatus.denied,
        ),
      ],
      status: ScanStatus.denied,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ScanRecordCard(record: record)),
      ),
    );

    expect(find.text('Acceso múltiple ×2'), findsOneWidget);
    expect(find.text('Denegado ×3'), findsNothing);
  });

  testWidgets('con filtro de desayuno el primer denegado muestra ×1', (
    tester,
  ) async {
    final record = ScanRecord(
      id: '5',
      code: 'ABC001',
      type: ScanType.solapine,
      scannedAt: DateTime(2026, 10, 9, 8),
      personaNombre: 'Pedro',
      personaSolapine: '1234',
      eventos: [
        EventoScan(
          evento: Evento.desayuno,
          timestamp: DateTime(2026, 10, 9, 8),
        ),
        EventoScan(
          evento: Evento.desayuno,
          timestamp: DateTime(2026, 10, 9, 8, 5),
          status: ScanStatus.denied,
        ),
        EventoScan(
          evento: Evento.desayunoDoble,
          timestamp: DateTime(2026, 10, 9, 8, 30),
        ),
      ],
      status: ScanStatus.reserved,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ScanRecordCard(
            record: record,
            eventosFiltrados: [Evento.desayuno],
          ),
        ),
      ),
    );

    expect(find.text('Desayuno'), findsOneWidget);
    expect(find.text('Acceso múltiple ×1'), findsOneWidget);
    expect(find.text('Doble desayuno'), findsNothing);
    expect(find.text('Acceso Exitoso'), findsNothing);
  });

  testWidgets('con filtro de doble desayuno no se cuela el denegado', (
    tester,
  ) async {
    final record = ScanRecord(
      id: '6',
      code: 'ABC001',
      type: ScanType.solapine,
      scannedAt: DateTime(2026, 10, 9, 8),
      personaNombre: 'Pedro',
      personaSolapine: '1234',
      eventos: [
        EventoScan(
          evento: Evento.desayuno,
          timestamp: DateTime(2026, 10, 9, 8),
        ),
        EventoScan(
          evento: Evento.desayuno,
          timestamp: DateTime(2026, 10, 9, 8, 5),
          status: ScanStatus.denied,
        ),
        EventoScan(
          evento: Evento.desayunoDoble,
          timestamp: DateTime(2026, 10, 9, 8, 30),
        ),
      ],
      status: ScanStatus.reserved,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ScanRecordCard(
            record: record,
            eventosFiltrados: [Evento.desayunoDoble],
          ),
        ),
      ),
    );

    expect(find.text('Doble desayuno'), findsOneWidget);
    expect(find.text('Acceso Exitoso'), findsOneWidget);
    expect(find.textContaining('Acceso Denegado'), findsNothing);
    expect(find.textContaining('Denegado ×'), findsNothing);
  });

  testWidgets(
    'la referencia contextual manda: muestra ese escaneo y su fecha',
    (tester) async {
      final record = ScanRecord(
        id: '7',
        code: 'ABC001',
        type: ScanType.solapine,
        scannedAt: DateTime(2026, 10, 8, 8),
        personaNombre: 'Pedro',
        personaSolapine: '1234',
        eventos: [
          EventoScan(
            evento: Evento.desayuno,
            timestamp: DateTime(2026, 10, 8, 8),
          ),
          EventoScan(
            evento: Evento.almuerzo,
            timestamp: DateTime(2026, 10, 9, 12),
            puerta: '222',
          ),
        ],
        status: ScanStatus.reserved,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ScanRecordCard(
              record: record,
              referencia: record.eventos.first,
            ),
          ),
        ),
      );

      expect(find.text('Desayuno'), findsOneWidget);
      expect(find.text('Almuerzo'), findsNothing);
      expect(find.textContaining('08/10/26'), findsOneWidget);
    },
  );

  testWidgets('un código fuera del catálogo se muestra como Usuario Inactivo', (
    tester,
  ) async {
    final record = ScanRecord(
      id: '8',
      code: 'XYZ999',
      type: ScanType.solapine,
      scannedAt: DateTime(2026, 10, 9, 8),
      eventos: [
        EventoScan(
          evento: Evento.desayuno,
          timestamp: DateTime(2026, 10, 9, 8),
          status: ScanStatus.inactive,
        ),
      ],
      status: ScanStatus.inactive,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ScanRecordCard(record: record)),
      ),
    );

    expect(find.text('Usuario Inactivo'), findsOneWidget);
    expect(find.text('No encontrado en lista'), findsNothing);
  });

  testWidgets('el badge muestra las iniciales del nombre', (tester) async {
    final record = ScanRecord(
      id: '9',
      code: 'ABC001',
      type: ScanType.solapine,
      scannedAt: DateTime(2026, 10, 9, 8),
      personaNombre: 'Victor Cardoso',
      personaSolapine: '1234',
      eventos: [
        EventoScan(
          evento: Evento.desayuno,
          timestamp: DateTime(2026, 10, 9, 8),
        ),
      ],
      status: ScanStatus.reserved,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ScanRecordCard(record: record)),
      ),
    );

    expect(find.text('VC'), findsOneWidget);
    expect(find.byIcon(Icons.tag), findsNothing);
  });

  testWidgets('sin nombre el badge conserva el icono por tipo', (tester) async {
    final record = ScanRecord(
      id: '10',
      code: 'XYZ999',
      type: ScanType.solapine,
      scannedAt: DateTime(2026, 10, 9, 8),
      eventos: [
        EventoScan(
          evento: Evento.desayuno,
          timestamp: DateTime(2026, 10, 9, 8),
          status: ScanStatus.inactive,
        ),
      ],
      status: ScanStatus.inactive,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ScanRecordCard(record: record)),
      ),
    );

    expect(find.byIcon(Icons.tag), findsOneWidget);
  });

  testWidgets('dos puertas el mismo día muestran "Acceso cruzado"', (
    tester,
  ) async {
    final record = ScanRecord(
      id: '11',
      code: 'ABC001',
      type: ScanType.solapine,
      scannedAt: DateTime(2026, 10, 9, 8),
      personaNombre: 'Pedro',
      personaSolapine: '1234',
      eventos: [
        EventoScan(
          evento: Evento.desayuno,
          timestamp: DateTime(2026, 10, 9, 8),
          puerta: '121',
        ),
        EventoScan(
          evento: Evento.desayuno,
          timestamp: DateTime(2026, 10, 9, 8, 30),
          puerta: '131',
          status: ScanStatus.denied,
        ),
      ],
      status: ScanStatus.denied,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ScanRecordCard(record: record)),
      ),
    );

    expect(find.text('Acceso cruzado ×1'), findsOneWidget);
  });

  testWidgets('puerta repetida más otra puerta muestran ambos tipos', (
    tester,
  ) async {
    final record = ScanRecord(
      id: '12',
      code: 'ABC001',
      type: ScanType.solapine,
      scannedAt: DateTime(2026, 10, 9, 8),
      personaNombre: 'Pedro',
      personaSolapine: '1234',
      eventos: [
        EventoScan(
          evento: Evento.desayuno,
          timestamp: DateTime(2026, 10, 9, 8),
          puerta: '121',
        ),
        EventoScan(
          evento: Evento.desayuno,
          timestamp: DateTime(2026, 10, 9, 8, 5),
          puerta: '121',
          status: ScanStatus.denied,
        ),
        EventoScan(
          evento: Evento.desayuno,
          timestamp: DateTime(2026, 10, 9, 8, 9),
          puerta: '131',
          status: ScanStatus.denied,
        ),
      ],
      status: ScanStatus.denied,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ScanRecordCard(record: record)),
      ),
    );

    expect(find.text('Acceso múltiple y cruzado ×2'), findsOneWidget);
  });

  testWidgets('una tarjeta muestra "Tarjeta: <code>"', (tester) async {
    final record = ScanRecord(
      id: '14',
      code: 'ABCDEF',
      type: ScanType.tarjeta,
      scannedAt: DateTime(2026, 11, 9, 8),
      personaSolapine: 'ABCDEF',
      eventos: [
        EventoScan(
          evento: Evento.desayuno,
          timestamp: DateTime(2026, 11, 9, 8),
          puerta: '111',
        ),
      ],
      status: ScanStatus.reserved,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ScanRecordCard(record: record)),
      ),
    );

    expect(find.text('Tarjeta: ABCDEF'), findsOneWidget);
    expect(find.text('Solapín: ABCDEF'), findsNothing);
  });

  testWidgets('un registro manual sin persona muestra solo el solapín', (
    tester,
  ) async {
    final record = ScanRecord(
      id: '13',
      code: 'T99999',
      type: ScanType.solapine,
      scannedAt: DateTime(2026, 10, 18, 8),
      personaSolapine: 'T99999',
      eventos: [
        EventoScan(
          evento: Evento.desayuno,
          timestamp: DateTime(2026, 10, 18, 8),
          puerta: '121',
        ),
      ],
      status: ScanStatus.reserved,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ScanRecordCard(record: record)),
      ),
    );

    expect(find.text('Solapín: T99999'), findsOneWidget);
    expect(find.text('Acceso Exitoso'), findsOneWidget);
    // Sin persona no hay categoría que mostrar.
    expect(find.text('Interno'), findsNothing);
    expect(find.text('Externo'), findsNothing);
  });

  testWidgets('la tarjeta muestra el solapín público, no el código de barras', (
    tester,
  ) async {
    final record = ScanRecord(
      id: '16',
      code: 'T1118643',
      type: ScanType.solapine,
      scannedAt: DateTime(2026, 11, 9, 8),
      personaNombre: 'Ana Perez',
      personaSolapine: 'T171750',
      eventos: [
        EventoScan(
          evento: Evento.desayuno,
          timestamp: DateTime(2026, 11, 9, 8),
          puerta: '111',
        ),
      ],
      status: ScanStatus.reserved,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ScanRecordCard(record: record)),
      ),
    );

    expect(find.text('Solapín: T171750'), findsOneWidget);
    // 'T1118643' es el codigoSolapin: es privado y no se muestra.
    expect(find.text('T1118643'), findsNothing);
  });

  testWidgets('la card muestra el origen del intento (Escaneado)', (
    tester,
  ) async {
    final record = ScanRecord(
      id: '15',
      code: 'ABC001',
      type: ScanType.solapine,
      scannedAt: DateTime(2026, 10, 9, 8),
      personaNombre: 'Pedro',
      personaSolapine: '1234',
      eventos: [
        EventoScan(
          evento: Evento.desayuno,
          timestamp: DateTime(2026, 10, 9, 8),
          canal: CanalIngreso.escaneado,
        ),
      ],
      status: ScanStatus.reserved,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ScanRecordCard(record: record)),
      ),
    );

    expect(find.text('Escaneado'), findsOneWidget);
    expect(find.text('Torpedo'), findsNothing);
  });

  testWidgets('un ingreso a mano se muestra como Torpedo', (tester) async {
    final record = ScanRecord(
      id: '16',
      code: 'ABC001',
      type: ScanType.solapine,
      scannedAt: DateTime(2026, 10, 9, 8),
      personaNombre: 'Pedro',
      personaSolapine: '1234',
      eventos: [
        EventoScan(
          evento: Evento.desayuno,
          timestamp: DateTime(2026, 10, 9, 8),
          canal: CanalIngreso.manual,
        ),
      ],
      status: ScanStatus.reserved,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ScanRecordCard(record: record)),
      ),
    );

    expect(find.text('Torpedo'), findsOneWidget);
    expect(find.text('Escaneado'), findsNothing);
  });

  testWidgets('el chip sigue al intento de referencia, no al último', (
    tester,
  ) async {
    final escaneado = EventoScan(
      evento: Evento.desayuno,
      timestamp: DateTime(2026, 10, 9, 8),
      canal: CanalIngreso.escaneado,
    );
    final torpedo = EventoScan(
      evento: Evento.almuerzo,
      timestamp: DateTime(2026, 10, 9, 12),
      canal: CanalIngreso.manual,
    );
    final record = ScanRecord(
      id: '17',
      code: 'ABC001',
      type: ScanType.solapine,
      scannedAt: DateTime(2026, 10, 9, 8),
      personaNombre: 'Pedro',
      personaSolapine: '1234',
      eventos: [escaneado, torpedo],
      status: ScanStatus.reserved,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ScanRecordCard(record: record, referencia: escaneado),
        ),
      ),
    );

    expect(find.text('Escaneado'), findsOneWidget);
    expect(find.text('Torpedo'), findsNothing);
  });

  testWidgets('un registro sin eventos no muestra chip de origen', (
    tester,
  ) async {
    final record = ScanRecord(
      id: '18',
      code: 'ABC001',
      type: ScanType.solapine,
      scannedAt: DateTime(2026, 10, 9, 8),
      personaNombre: 'Pedro',
      personaSolapine: '1234',
      eventos: const [],
      status: ScanStatus.reserved,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ScanRecordCard(record: record)),
      ),
    );

    expect(find.text('Escaneado'), findsNothing);
    expect(find.text('Torpedo'), findsNothing);
  });
}
