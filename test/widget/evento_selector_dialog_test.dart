import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/presentation/providers/evento_provider.dart';
import 'package:escaner_1/presentation/widgets/dialogs/evento_selector_dialog.dart';

void main() {
  Future<EventoProvider> abrirDialogo(
    WidgetTester tester, {
    Evento? inicial,
  }) async {
    final provider = EventoProvider();
    if (inicial != null) {
      provider.seleccionarEvento(inicial);
    }
    await tester.pumpWidget(
      ChangeNotifierProvider<EventoProvider>.value(
        value: provider,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => EventoSelectorDialog.show(context),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    return provider;
  }

  testWidgets('agrupa por Sencillo y Doble sin textos "Estado"', (
    tester,
  ) async {
    await abrirDialogo(tester);

    expect(find.text('Sencillo'), findsOneWidget);
    expect(find.text('Doble'), findsOneWidget);
    expect(find.textContaining('Estado 1'), findsNothing);
    expect(find.textContaining('Estado 2'), findsNothing);
    expect(find.text('Desayuno'), findsOneWidget);
    expect(find.text('Doble desayuno'), findsOneWidget);
  });

  testWidgets('Aceptar se habilita al elegir y devuelve el evento', (
    tester,
  ) async {
    final provider = await abrirDialogo(tester);

    final aceptar = find.widgetWithText(FilledButton, 'Aceptar');
    expect(tester.widget<FilledButton>(aceptar).onPressed, isNull);

    await tester.tap(find.text('Almuerzo'));
    await tester.pump();
    await tester.tap(aceptar);
    await tester.pumpAndSettle();

    expect(provider.eventoActual, Evento.almuerzo);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('preselecciona el evento activo y habilita Aceptar', (
    tester,
  ) async {
    final provider = await abrirDialogo(tester, inicial: Evento.almuerzoDoble);

    final fila = find
        .ancestor(
          of: find.text('Doble almuerzo'),
          matching: find.byType(InkWell),
        )
        .first;
    expect(
      find.descendant(
        of: fila,
        matching: find.byIcon(Icons.radio_button_checked),
      ),
      findsOneWidget,
    );

    final aceptar = find.widgetWithText(FilledButton, 'Aceptar');
    expect(tester.widget<FilledButton>(aceptar).onPressed, isNotNull);

    await tester.tap(aceptar);
    await tester.pumpAndSettle();

    expect(provider.eventoActual, Evento.almuerzoDoble);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('Cancelar no cambia el evento', (tester) async {
    final provider = await abrirDialogo(tester);

    await tester.tap(find.text('Almuerzo'));
    await tester.pump();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(provider.eventoActual, isNull);
    expect(find.byType(AlertDialog), findsNothing);
  });
}
