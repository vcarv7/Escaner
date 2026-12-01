import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:escaner_1/presentation/widgets/reporte/export_format_sheet.dart';

void main() {
  testWidgets('muestra Excel y PDF y devuelve la opción elegida', (
    tester,
  ) async {
    FormatoExportacion? elegido;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                elegido = await showExportFormatSheet(context);
              },
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Exportar lista de accesos'), findsOneWidget);
    expect(find.text('Excel (.xlsx)'), findsOneWidget);
    expect(find.text('PDF (.pdf)'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('export_pdf_option')));
    await tester.pumpAndSettle();

    expect(elegido, FormatoExportacion.pdf);
  });
}
