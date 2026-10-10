import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';
import 'package:escaner_1/presentation/widgets/scan_item/scan_record_card.dart';

void main() {
  testWidgets('un código no encontrado se muestra como tal, no como inactivo',
      (tester) async {
    final record = ScanRecord(
      id: 'id-1',
      code: 'XYZ999',
      type: ScanType.solapine,
      scannedAt: DateTime(2026, 10, 9, 8, 0),
      eventos: [
        EventoScan(
          evento: Evento.desayuno,
          timestamp: DateTime(2026, 10, 9, 8, 0),
          status: ScanStatus.inactive,
        ),
      ],
      status: ScanStatus.inactive,
    );

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: ScanRecordCard(record: record))),
    );

    expect(find.text('No encontrado en lista'), findsOneWidget);
    expect(find.textContaining('Usuario Inactivo'), findsNothing);
  });
}
