import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:escaner_1/presentation/providers/scan_feedback_provider.dart';
import 'package:escaner_1/presentation/widgets/scanner/scan_feedback_banner.dart';

void main() {
  late ScanFeedbackProvider provider;

  setUp(() => provider = ScanFeedbackProvider());
  tearDown(() => provider.dispose());

  Future<void> montar(WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<ScanFeedbackProvider>.value(
        value: provider,
        child: const MaterialApp(
          home: Scaffold(body: ScanFeedbackBanner()),
        ),
      ),
    );
  }

  testWidgets('muestra título y subtítulo', (tester) async {
    await montar(tester);

    provider.mostrar(
      tipo: ScanFeedbackType.success,
      titulo: 'Ana Pérez',
      subtitulo: 'Interno',
    );
    await tester.pump();

    expect(find.text('Ana Pérez'), findsOneWidget);
    expect(find.text('Interno'), findsOneWidget);

    // Cierra el banner y cancela su temporizador de 8 s.
    provider.cerrar();
    await tester.pumpAndSettle();
  });

  testWidgets('la X cierra el banner', (tester) async {
    await montar(tester);

    provider.mostrar(
      tipo: ScanFeedbackType.error,
      titulo: 'Acceso múltiple',
      subtitulo: '2ª vez',
    );
    await tester.pump();
    expect(find.text('Acceso múltiple'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('scan_feedback_close')));
    await tester.pumpAndSettle();

    expect(find.text('Acceso múltiple'), findsNothing);
  });

  testWidgets('se oculta solo a los 8 segundos', (tester) async {
    await montar(tester);

    provider.mostrar(
      tipo: ScanFeedbackType.success,
      titulo: 'Ana Pérez',
    );
    await tester.pump();
    expect(find.text('Ana Pérez'), findsOneWidget);

    await tester.pump(const Duration(seconds: 8));
    await tester.pumpAndSettle();

    expect(find.text('Ana Pérez'), findsNothing);
  });
}
