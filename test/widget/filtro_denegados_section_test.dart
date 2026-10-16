import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';
import 'package:escaner_1/presentation/providers/settings_provider.dart';
import 'package:escaner_1/presentation/widgets/filtros/filtro_denegados_section.dart';

void main() {
  Future<void> montar(
    WidgetTester tester,
    FiltroData inicial,
    void Function(FiltroData) capturar,
  ) async {
    await tester.binding.setSurfaceSize(const Size(600, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FiltroDenegadosSection(
            filtro: inicial,
            onChanged: capturar,
          ),
        ),
      ),
    );
  }

  testWidgets('tocar múltiple emite el filtro con ese tipo', (tester) async {
    FiltroData? emitido;
    await montar(
        tester, FiltroData(fecha: DateTime(2026, 10, 9)), (f) => emitido = f);

    await tester.tap(find.text('Acceso múltiple'));
    await tester.pump();

    expect(emitido?.tiposDenegados, [TipoDenegado.multiple]);
  });

  testWidgets('tocar cruzado agrega a la selección', (tester) async {
    FiltroData? emitido;
    await montar(
      tester,
      FiltroData(
        fecha: DateTime(2026, 10, 9),
        tiposDenegados: [TipoDenegado.multiple],
      ),
      (f) => emitido = f,
    );

    await tester.tap(find.text('Acceso cruzado'));
    await tester.pump();

    expect(emitido?.tiposDenegados,
        [TipoDenegado.multiple, TipoDenegado.cruzado]);
  });

  testWidgets('destocar quita de la selección', (tester) async {
    FiltroData? emitido;
    await montar(
      tester,
      FiltroData(
        fecha: DateTime(2026, 10, 9),
        tiposDenegados: [TipoDenegado.cruzado],
      ),
      (f) => emitido = f,
    );

    await tester.tap(find.text('Acceso cruzado'));
    await tester.pump();

    expect(emitido?.tiposDenegados, isEmpty);
  });
}
