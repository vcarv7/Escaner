import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/core/theme/app_theme.dart';
import 'package:escaner_1/presentation/widgets/dialogs/puerta_selector_dialog.dart';

void main() {
  Future<void> abrirDialogo(
    WidgetTester tester, {
    String? initialPuerta,
    void Function(String?)? onResult,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                final resultado = await PuertaSelectorDialog.show(
                  context,
                  initialPuerta: initialPuerta,
                );
                onResult?.call(resultado);
              },
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  testWidgets('Aceptar empieza deshabilitado y ya no existe OK',
      (tester) async {
    await abrirDialogo(tester);

    final aceptar = find.widgetWithText(FilledButton, 'Aceptar');
    expect(aceptar, findsOneWidget);
    expect(tester.widget<FilledButton>(aceptar).onPressed, isNull);
    expect(find.text('OK'), findsNothing);
  });

  testWidgets('con initialPuerta devuelve la puerta y usa los colores SIGA',
      (tester) async {
    String? seleccion;
    await abrirDialogo(
      tester,
      initialPuerta: '111',
      onResult: (r) => seleccion = r,
    );

    // El primer nivel es el Complejo, no el comedor.
    expect(find.text('Complejo 1'), findsOneWidget);
    expect(find.textContaining('Comedor'), findsNothing);

    final marcado = tester.widget<Icon>(find.byIcon(Icons.radio_button_checked));
    expect(marcado.color, AppTheme.primary);

    final sinMarcar =
        tester.widgetList<Icon>(find.byIcon(Icons.radio_button_off)).first;
    expect(sinMarcar.color, AppTheme.textDescription);

    await tester.tap(find.widgetWithText(FilledButton, 'Aceptar'));
    await tester.pumpAndSettle();

    expect(seleccion, '111');
  });

  testWidgets('al tocar otra puerta la selección cambia de color',
      (tester) async {
    await abrirDialogo(tester, initialPuerta: '111');

    await tester.tap(find.text('112'));
    await tester.pump();

    final fila112 = find.widgetWithText(InkWell, '112');
    final marcadoEn112 = find.descendant(
      of: fila112,
      matching: find.byIcon(Icons.radio_button_checked),
    );
    expect(marcadoEn112, findsOneWidget);
    expect(tester.widget<Icon>(marcadoEn112).color, AppTheme.primary);
  });
}
