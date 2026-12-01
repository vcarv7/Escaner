import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';
import 'package:escaner_1/presentation/providers/settings_provider.dart';
import 'package:escaner_1/presentation/widgets/filtros/filtro_credencial_section.dart';

void main() {
  Future<void> montar(
    WidgetTester tester,
    FiltroData inicial,
    void Function(FiltroData) capturar, {
    List<String> tiposTarjeta = const ['Nuevo Ingreso', 'Familiar'],
    bool mostrarAyuda = true,
  }) async {
    await tester.binding.setSurfaceSize(const Size(600, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FiltroCredencialSection(
            filtro: inicial,
            tiposTarjeta: tiposTarjeta,
            mostrarAyuda: mostrarAyuda,
            onChanged: capturar,
          ),
        ),
      ),
    );
  }

  testWidgets('tocar Solapín emite el filtro con esa credencial', (
    tester,
  ) async {
    FiltroData? emitido;
    await montar(
      tester,
      FiltroData(fecha: DateTime(2026, 10, 9)),
      (f) => emitido = f,
    );

    await tester.tap(find.text('Solapín'));
    await tester.pump();

    expect(emitido?.credenciales, [ScanType.solapine]);
  });

  testWidgets('tocar Tarjeta agrega la credencial a la selección', (
    tester,
  ) async {
    FiltroData? emitido;
    await montar(
      tester,
      FiltroData(
        fecha: DateTime(2026, 10, 9),
        credenciales: [ScanType.solapine],
      ),
      (f) => emitido = f,
    );

    await tester.tap(find.text('Tarjeta'));
    await tester.pump();

    expect(emitido?.credenciales, [ScanType.solapine, ScanType.tarjeta]);
  });

  testWidgets('el grupo de tipo aparece solo con Tarjeta seleccionada', (
    tester,
  ) async {
    await montar(
      tester,
      FiltroData(fecha: DateTime(2026, 10, 9)),
      (_) {},
    );

    expect(find.text('Tipo de tarjeta'), findsNothing);

    await montar(
      tester,
      FiltroData(
        fecha: DateTime(2026, 10, 9),
        credenciales: [ScanType.tarjeta],
      ),
      (_) {},
    );

    expect(find.text('Tipo de tarjeta'), findsOneWidget);
    expect(find.text('Nuevo Ingreso'), findsOneWidget);
    expect(find.text('Familiar'), findsOneWidget);
  });

  testWidgets('sin tipos cargados no muestra el grupo de tipo', (tester) async {
    await montar(
      tester,
      FiltroData(
        fecha: DateTime(2026, 10, 9),
        credenciales: [ScanType.tarjeta],
      ),
      (_) {},
      tiposTarjeta: const [],
    );

    expect(find.text('Tipo de tarjeta'), findsNothing);
  });

  testWidgets('tocar un tipo de tarjeta emite la selección', (tester) async {
    FiltroData? emitido;
    await montar(
      tester,
      FiltroData(
        fecha: DateTime(2026, 10, 9),
        credenciales: [ScanType.tarjeta],
      ),
      (f) => emitido = f,
    );

    await tester.tap(find.text('Familiar'));
    await tester.pump();

    expect(emitido?.tiposTarjeta, ['Familiar']);
  });

  testWidgets('destildar Tarjeta limpia el tipo de tarjeta', (tester) async {
    FiltroData? emitido;
    await montar(
      tester,
      FiltroData(
        fecha: DateTime(2026, 10, 9),
        credenciales: [ScanType.tarjeta],
        tiposTarjeta: ['Familiar'],
      ),
      (f) => emitido = f,
    );

    await tester.tap(find.text('Tarjeta'));
    await tester.pump();

    expect(emitido?.credenciales, isEmpty);
    expect(emitido?.tiposTarjeta, isEmpty);
  });

  testWidgets('destildar Solapín conserva el tipo de tarjeta', (tester) async {
    FiltroData? emitido;
    await montar(
      tester,
      FiltroData(
        fecha: DateTime(2026, 10, 9),
        credenciales: [ScanType.solapine, ScanType.tarjeta],
        tiposTarjeta: ['Familiar'],
      ),
      (f) => emitido = f,
    );

    await tester.tap(find.text('Solapín'));
    await tester.pump();

    expect(emitido?.credenciales, [ScanType.tarjeta]);
    expect(emitido?.tiposTarjeta, ['Familiar']);
  });
}
