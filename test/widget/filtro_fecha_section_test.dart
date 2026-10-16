import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/presentation/providers/settings_provider.dart';
import 'package:escaner_1/presentation/widgets/filtros/filtro_fecha_section.dart';

void main() {
  Future<void> montar(
    WidgetTester tester,
    FiltroData inicial,
    void Function(FiltroData) capturar,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FiltroFechaSection(filtro: inicial, onChanged: capturar),
        ),
      ),
    );
  }

  testWidgets('cambiar a Predefinido emite el filtro con ese tipo',
      (tester) async {
    FiltroData? emitido;
    await montar(
      tester,
      FiltroData(fecha: DateTime(2026, 10, 9)),
      (f) => emitido = f,
    );

    await tester.tap(find.text('Predefinido'));
    await tester.pump();

    expect(emitido?.tipoRango, TipoRangoFecha.predefinido);
  });

  testWidgets('predefinido: elegir Ayer emite ese rango', (tester) async {
    FiltroData? emitido;
    await montar(
      tester,
      FiltroData(
        fecha: DateTime(2026, 10, 9),
        tipoRango: TipoRangoFecha.predefinido,
      ),
      (f) => emitido = f,
    );

    await tester.tap(find.text('Hoy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ayer').last);
    await tester.pumpAndSettle();

    expect(emitido?.predefinido, RangoPredefinido.ayer);
  });

  testWidgets('rango personalizado muestra inicio y fin', (tester) async {
    await montar(
      tester,
      FiltroData(
        fecha: DateTime(2026, 10, 9),
        tipoRango: TipoRangoFecha.personalizado,
        fechaInicio: DateTime(2026, 10, 1),
      ),
      (_) {},
    );

    expect(find.text('Inicio'), findsOneWidget);
    expect(find.text('Fin'), findsOneWidget);
    expect(find.text('1/10/2026'), findsOneWidget);
    expect(find.text('Seleccionar'), findsOneWidget);
  });
}
