import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/core/theme/scanner_theme.dart';
import 'package:escaner_1/presentation/widgets/common/siga_fab.dart';

void main() {
  testWidgets('SigaFab mide 56x56 con el radio de card', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          floatingActionButton: SigaFab(
            key: const ValueKey('siga_fab'),
            heroTag: 'test',
            semanticsLabel: 'Acción',
            onPressed: () {},
            icon: const Icon(Icons.add, size: 28),
          ),
        ),
      ),
    );

    expect(
      tester.getSize(find.byKey(const ValueKey('siga_fab'))),
      const Size(56, 56),
    );

    final fab = tester.widget<FloatingActionButton>(
      find.byType(FloatingActionButton),
    );
    final shape = fab.shape! as RoundedRectangleBorder;
    expect(shape.borderRadius, BorderRadius.circular(ScannerTheme.radiusCard));
    expect(fab.backgroundColor, ScannerTheme.brand700);
  });

  testWidgets('SigaFab deshabilitado se atenúa y no dispara', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          floatingActionButton: SigaFab(
            heroTag: 'test',
            semanticsLabel: 'Acción bloqueada',
            onPressed: null,
            icon: const Icon(Icons.add, size: 28),
          ),
        ),
      ),
    );

    final fab = tester.widget<FloatingActionButton>(
      find.byType(FloatingActionButton),
    );
    expect(fab.onPressed, isNull);
    expect(fab.backgroundColor, ScannerTheme.brand700.withValues(alpha: 0.38));
  });
}
