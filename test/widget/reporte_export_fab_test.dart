import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/presentation/widgets/reporte/reporte_export_fab.dart';

void main() {
  testWidgets('Exportar invoca el callback y muestra el texto corto', (
    tester,
  ) async {
    var exportado = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReporteExportFab(onPressed: () => exportado = true),
        ),
      ),
    );

    expect(find.text('Exportar'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('fab_exportar')));
    await tester.pump();

    expect(exportado, isTrue);
  });
}
