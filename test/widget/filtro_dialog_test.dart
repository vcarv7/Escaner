import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/presentation/providers/settings_provider.dart';
import 'package:escaner_1/presentation/widgets/dialogs/filtro_dialog.dart';

void main() {
  Future<void> abrirDialogo(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FiltroDialog(filtroInicial: FiltroData(fecha: DateTime.now())),
        ),
      ),
    );
  }

  testWidgets('Aplicar es FilledButton del mismo estilo que los selectores',
      (tester) async {
    await abrirDialogo(tester);

    final aplicar = find.widgetWithText(FilledButton, 'Aplicar');
    expect(aplicar, findsOneWidget);
    // A diferencia del selector de evento, aplicar siempre es válido.
    expect(tester.widget<FilledButton>(aplicar).onPressed, isNotNull);
    expect(find.byType(ElevatedButton), findsNothing);

    final texto = tester.widget<Text>(
      find.descendant(of: aplicar, matching: find.text('Aplicar')),
    );
    expect(texto.style?.fontSize, 15);
  });

  testWidgets('Limpiar y Cancelar usan el mismo tamaño de fuente',
      (tester) async {
    await abrirDialogo(tester);

    for (final label in ['Limpiar', 'Cancelar']) {
      expect(find.widgetWithText(TextButton, label), findsOneWidget);
      final texto = tester.widget<Text>(find.text(label));
      expect(texto.style?.fontSize, 15);
    }
  });
}
