import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:escaner_1/presentation/widgets/scanner/scanner_blockers.dart';

void main() {
  Future<void> montar(
    WidgetTester tester,
    List<ScannerBlocker> blockers,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ScannerBlockers(blockers: blockers)),
      ),
    );
    await tester.pump();
  }

  testWidgets('muestra los motivos activos y no usa catálogo', (tester) async {
    var tocados = 0;
    await montar(tester, [
      ScannerBlocker(
        icono: Icons.people_outline,
        etiqueta: 'Sin personas',
        semantica: 'Ir a Configuración para sincronizar',
        onTap: () => tocados++,
      ),
      ScannerBlocker(
        icono: Icons.restaurant,
        etiqueta: 'Sin evento',
        semantica: 'Seleccionar evento',
        onTap: () {},
      ),
      ScannerBlocker(
        icono: Icons.inventory_2_outlined,
        etiqueta: 'Sin plan',
        semantica: 'Ajustar plan',
        onTap: () {},
      ),
      ScannerBlocker(
        icono: Icons.door_front_door,
        etiqueta: 'Sin puerta',
        semantica: 'Seleccionar puerta',
        onTap: () {},
      ),
    ]);

    expect(find.text('Sin personas'), findsOneWidget);
    expect(find.text('Sin evento'), findsOneWidget);
    expect(find.text('Sin plan'), findsOneWidget);
    expect(find.text('Sin puerta'), findsOneWidget);
    expect(find.textContaining('cat'), findsNothing);

    await tester.tap(find.text('Sin personas'));
    await tester.pump();
    expect(tocados, 1);
  });

  testWidgets('sin bloqueos no dibuja chips', (tester) async {
    await montar(tester, const []);

    expect(find.byType(Wrap), findsNothing);
  });
}
