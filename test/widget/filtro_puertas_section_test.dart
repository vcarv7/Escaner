import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/presentation/providers/settings_provider.dart';
import 'package:escaner_1/presentation/widgets/filtros/filtro_puertas_section.dart';

void main() {
  Future<void> montar(
    WidgetTester tester,
    FiltroData inicial,
    void Function(FiltroData) capturar,
  ) async {
    await tester.binding.setSurfaceSize(const Size(600, 2000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: FiltroPuertasSection(filtro: inicial, onChanged: capturar),
          ),
        ),
      ),
    );
  }

  Future<void> elegirComplejo(WidgetTester tester, String complejo) async {
    await tester.tap(find.byKey(const ValueKey('filtro_puertas_complejo')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(complejo).last);
    await tester.pumpAndSettle();
  }

  testWidgets('sin complejo no muestra puertas', (tester) async {
    await montar(tester, FiltroData(fecha: DateTime(2026, 10, 9)), (_) {});

    expect(find.text('Elegí un complejo para ver sus puertas'), findsOneWidget);
    expect(find.text('111'), findsNothing);
  });

  testWidgets('al elegir un complejo muestra solo sus puertas', (tester) async {
    await montar(tester, FiltroData(fecha: DateTime(2026, 10, 9)), (_) {});

    await elegirComplejo(tester, 'Complejo 2');

    expect(find.text('221'), findsOneWidget);
    expect(find.text('111'), findsNothing);
  });

  testWidgets('tocar una puerta emite el filtro con esa puerta', (
    tester,
  ) async {
    FiltroData? emitido;
    await montar(
      tester,
      FiltroData(fecha: DateTime(2026, 10, 9)),
      (f) => emitido = f,
    );

    await elegirComplejo(tester, 'Complejo 1');
    await tester.tap(find.text('111'));
    await tester.pump();

    expect(emitido?.puertas, ['111']);
  });

  testWidgets('destocar quita de la selección', (tester) async {
    FiltroData? emitido;
    await montar(
      tester,
      FiltroData(fecha: DateTime(2026, 10, 9), puertas: ['111']),
      (f) => emitido = f,
    );

    await tester.tap(find.text('111'));
    await tester.pump();

    expect(emitido?.puertas, isEmpty);
  });
}
