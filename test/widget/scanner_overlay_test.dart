import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:escaner_1/presentation/widgets/scanner/scanner_overlay.dart';

void main() {
  Finder pinturasOverlay() => find.descendant(
    of: find.byType(ScannerOverlay),
    matching: find.byType(CustomPaint),
  );

  testWidgets('oculto no dibuja la banda', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ScannerOverlay(visible: false)),
      ),
    );

    expect(pinturasOverlay(), findsNothing);
  });

  testWidgets('la banda usa el ancho y alto esperados en 360 dp', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ScannerOverlay()),
      ),
    );

    // Scrim (pantalla completa) + esquinas (banda).
    final pinturas = tester.widgetList<CustomPaint>(pinturasOverlay()).toList();
    expect(pinturas.length, 2);

    final banda = tester.getSize(find.byWidget(pinturas[1]));
    expect(banda.width, 328); // 360 - 16 de margen por lado
    expect(banda.height, 140);
  });
}
