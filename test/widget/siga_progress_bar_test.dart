import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:escaner_1/presentation/widgets/common/siga_progress_bar.dart';

void main() {
  testWidgets('usa 8 dp, extremos redondeados y el color recibido', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SigaProgressBar(value: 0.5, color: Colors.red),
        ),
      ),
    );

    final barra = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(barra.value, 0.5);
    expect(barra.minHeight, 8);
    expect(barra.valueColor!.value, Colors.red);
    expect(barra.backgroundColor, Colors.red.withValues(alpha: 0.15));

    final recorte = tester.widget<ClipRRect>(
      find.descendant(
        of: find.byType(SigaProgressBar),
        matching: find.byType(ClipRRect),
      ),
    );
    expect(recorte.borderRadius, BorderRadius.circular(4));
  });
}
