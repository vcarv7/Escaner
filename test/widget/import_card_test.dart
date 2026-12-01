import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/presentation/widgets/settings/import_card.dart';

void main() {
  testWidgets('Elegir archivo invoca el callback', (tester) async {
    var importado = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ImportCard(onImportar: () => importado = true)),
      ),
    );

    expect(find.text('Importar lista de accesos'), findsOneWidget);
    expect(find.text('Elegir archivo'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('settings_importar')));
    await tester.pump();

    expect(importado, isTrue);
  });
}
