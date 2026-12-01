import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:escaner_1/core/theme/scanner_theme.dart';
import 'package:escaner_1/presentation/widgets/scanner/scanner_viewport.dart';

void main() {
  Future<void> montar(WidgetTester tester, {double ancho = 360}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: ancho,
              height: ScannerTheme.bandHeight,
              child: ScannerViewport(
                beam: const AlwaysStoppedAnimation<double>(0),
                trailing: const SizedBox(
                  key: ValueKey('fake_torch'),
                  width: 44,
                  height: 44,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('el marco es horizontal y no pasa del ancho máximo', (
    tester,
  ) async {
    await montar(tester);

    final frame = tester.getRect(find.byKey(const ValueKey('scanner_frame')));
    expect(frame.width, greaterThan(frame.height * 2));
    expect(frame.width, lessThanOrEqualTo(ScannerTheme.viewportMaxWidth));
  });

  testWidgets('quedan tres corchetes y la linterna ocupa el cuarto vértice', (
    tester,
  ) async {
    await montar(tester);

    expect(find.byKey(const ValueKey('frame_corner_top_left')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('frame_corner_bottom_left')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('frame_corner_bottom_right')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('frame_corner_top_right')), findsNothing);
    expect(find.byKey(const ValueKey('fake_torch')), findsOneWidget);
  });

  testWidgets('la linterna queda a ras de la esquina superior derecha', (
    tester,
  ) async {
    await montar(tester);

    final frame = tester.getRect(find.byKey(const ValueKey('scanner_frame')));
    final torch = tester.getRect(find.byKey(const ValueKey('fake_torch')));

    expect(torch.right, closeTo(frame.right, 0.5));
    expect(torch.top, closeTo(frame.top, 0.5));
    expect(frame.contains(torch.center), isTrue);
    expect(torch.left, greaterThanOrEqualTo(frame.left));
    expect(torch.bottom, lessThanOrEqualTo(frame.bottom));
  });

  testWidgets('el marco ya no muestra la instrucción', (tester) async {
    await montar(tester);

    expect(
      find.descendant(
        of: find.byType(ScannerViewport),
        matching: find.byType(Text),
      ),
      findsNothing,
    );
  });

  testWidgets('en una banda angosta no desborda', (tester) async {
    await montar(tester, ancho: 320);

    expect(tester.takeException(), isNull);
    final frame = tester.getSize(find.byKey(const ValueKey('scanner_frame')));
    expect(
      frame.width,
      lessThanOrEqualTo(320 - ScannerTheme.viewportHorizontalInset * 2),
    );
  });
}
