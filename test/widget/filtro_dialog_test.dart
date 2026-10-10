import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:escaner_1/domain/entities/evento.dart';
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

  testWidgets('permite varios eventos y varias puertas y los aplica',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsProvider();

    // El diálogo creció al agrupar con el estilo de los selectores.
    await tester.binding.setSurfaceSize(const Size(600, 2600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ChangeNotifierProvider<SettingsProvider>.value(
        value: settings,
        child: MaterialApp(
          home: Scaffold(
            body: FiltroDialog(filtroInicial: FiltroData(fecha: DateTime.now())),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Desayuno'));
    await tester.tap(find.text('Almuerzo'));
    await tester.pump();
    expect(find.byIcon(Icons.check_box), findsNWidgets(2));

    await tester.tap(find.text('111'));
    await tester.tap(find.text('112'));
    await tester.pump();
    expect(find.byIcon(Icons.check_box), findsNWidgets(4));

    await tester.tap(find.widgetWithText(FilledButton, 'Aplicar'));
    await tester.pumpAndSettle();

    expect(
      settings.filtro.eventos,
      containsAll([Evento.desayuno, Evento.almuerzo]),
    );
    expect(settings.filtro.puertas, containsAll(['111', '112']));
  });
}
