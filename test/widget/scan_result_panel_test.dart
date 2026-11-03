import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';
import 'package:escaner_1/presentation/providers/scan_feedback_provider.dart';
import 'package:escaner_1/presentation/widgets/scanner/scan_result_panel.dart';

void main() {
  ScanRecord record({
    String? nombre = 'Ana Pérez',
    String? solapin = 'T123',
    String? code = 'T123',
    int categoria = 0,
    String area = 'Dirección de Prueba',
  }) {
    final ahora = DateTime.now();
    return ScanRecord(
      id: 'r1',
      code: code ?? 'T123',
      type: ScanType.solapine,
      scannedAt: ahora,
      personaId: nombre == null ? null : 'p1',
      personaSolapine: solapin,
      personaNombre: nombre,
      personaArea: area,
      categoriaResidente: categoria,
      eventos: [
        EventoScan(evento: Evento.desayuno, timestamp: ahora, puerta: '111'),
      ],
      status: ScanStatus.reserved,
    );
  }

  Future<void> montar(WidgetTester tester, ScanFeedbackEvent? ultimo) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ScanResultPanel(
            evento: null,
            consumidas: 0,
            ultimo: ultimo,
          ),
        ),
      ),
    );
  }

  testWidgets('sin escaneos muestra el estado listo', (tester) async {
    await montar(tester, null);

    expect(find.text('LISTO PARA ESCANEAR'), findsOneWidget);
    expect(
      find.text('Escanea un solapín para ver el resultado'),
      findsOneWidget,
    );
  });

  testWidgets('reservado: badge verde e identidad', (tester) async {
    await montar(
      tester,
      ScanFeedbackEvent(
        id: 1,
        tipo: ScanFeedbackType.success,
        titulo: 'Ana Pérez',
        subtitulo: 'Externo',
        record: record(),
      ),
    );

    expect(find.text('ACCESO PERMITIDO'), findsOneWidget);
    expect(find.text('RESERVADO'), findsOneWidget);
    expect(find.text('Ana Pérez'), findsOneWidget);
    expect(find.text('Solapín: T123 · Externo'), findsOneWidget);
  });

  testWidgets('denegado: badge rojo con el motivo', (tester) async {
    await montar(
      tester,
      ScanFeedbackEvent(
        id: 2,
        tipo: ScanFeedbackType.error,
        titulo: 'Acceso múltiple',
        record: record(),
      ),
    );

    expect(find.text('ACCESO DENEGADO · MÚLTIPLE'), findsOneWidget);
    expect(find.text('Ana Pérez'), findsOneWidget);
  });

  testWidgets('inactivo: badge ámbar con el código', (tester) async {
    await montar(
      tester,
      const ScanFeedbackEvent(
        id: 3,
        tipo: ScanFeedbackType.warning,
        titulo: 'Usuario Inactivo',
        subtitulo: 'T999',
      ),
    );

    expect(find.text('USUARIO INACTIVO'), findsOneWidget);
    expect(find.text('T999'), findsNWidgets(2)); // pill + identidad
    expect(find.text('Código fuera del catálogo'), findsOneWidget);
  });

  testWidgets('ingreso manual desconocido: pill REGISTRADO', (tester) async {
    await montar(
      tester,
      ScanFeedbackEvent(
        id: 4,
        tipo: ScanFeedbackType.success,
        titulo: 'TRCBB',
        record: record(
          nombre: null,
          solapin: null,
          code: 'TRCBB',
        ),
      ),
    );

    expect(find.text('ACCESO PERMITIDO'), findsOneWidget);
    expect(find.text('REGISTRADO'), findsOneWidget);
    expect(find.text('TRCBB'), findsOneWidget);
    expect(find.text('Solapín: TRCBB'), findsOneWidget);
  });

  testWidgets('el perfil muestra el área y la actividad de hoy', (
    tester,
  ) async {
    await montar(
      tester,
      ScanFeedbackEvent(
        id: 5,
        tipo: ScanFeedbackType.success,
        titulo: 'Ana Pérez',
        record: record(),
      ),
    );

    expect(find.text('Área'), findsOneWidget);
    expect(find.text('Dirección de Prueba'), findsOneWidget);
    expect(find.text('ACTIVIDAD DE HOY'), findsOneWidget);
    expect(find.text('Desayuno · 111'), findsOneWidget);
    expect(find.text('Reservado'), findsWidgets);
  });
}
