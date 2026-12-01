import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/presentation/widgets/reporte/reporte_export_fab.dart';

void main() {
  testWidgets('Exportar es un FAB de 56x56 solo con ícono', (tester) async {
    var exportado = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReporteExportFab(onPressed: () => exportado = true),
        ),
      ),
    );

    // Igual que el FAB del Escáner: solo ícono, sin texto visible.
    expect(find.text('Exportar'), findsNothing);
    expect(find.byType(FloatingActionButton), findsOneWidget);

    final fab = find.byKey(const ValueKey('fab_exportar'));
    expect(tester.getSize(fab), const Size(56, 56));

    await tester.tap(fab);
    await tester.pump();

    expect(exportado, isTrue);
  });
}
