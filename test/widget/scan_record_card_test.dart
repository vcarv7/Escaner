import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';
import 'package:escaner_1/presentation/widgets/scan_item/scan_record_card.dart';

void main() {
  testWidgets('muestra solo el último evento, no el acumulado del día',
      (tester) async {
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
      MaterialApp(home: Scaffold(body: ScanRecordCard(record: record))),
    );

    expect(find.text('Almuerzo'), findsOneWidget);
    expect(find.text('Desayuno'), findsNothing);
    expect(find.text('Reservado'), findsOneWidget);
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
      MaterialApp(home: Scaffold(body: ScanRecordCard(record: record))),
    );

    expect(find.text('Ana Lopez'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
