import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/presentation/widgets/overlay/overlay_message.dart';

void main() {
  Future<void> montar(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.only(top: 200),
            child: Builder(
              builder: (context) => Column(
                children: [
                  TextButton(
                    onPressed: () => OverlayMessage.success(context, 'primero'),
                    child: const Text('mostrar uno'),
                  ),
                  TextButton(
                    onPressed: () => OverlayMessage.success(context, 'segundo'),
                    child: const Text('mostrar dos'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('un banner nuevo reemplaza al anterior', (tester) async {
    await montar(tester);

    await tester.tap(find.text('mostrar uno'));
    await tester.pump();
    expect(find.text('primero'), findsOneWidget);
    expect(find.byKey(const ValueKey('overlay_close_button')), findsOneWidget);

    await tester.tap(find.text('mostrar dos'));
    await tester.pump();
    expect(find.text('primero'), findsNothing);
    expect(find.text('segundo'), findsOneWidget);
    expect(find.byKey(const ValueKey('overlay_close_button')), findsOneWidget);

    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
    expect(find.text('segundo'), findsNothing);
  });

  testWidgets('el botón X cierra el banner', (tester) async {
    await montar(tester);

    await tester.tap(find.text('mostrar uno'));
    await tester.pumpAndSettle();
    expect(find.text('primero'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('overlay_close_button')));
    await tester.pumpAndSettle();

    expect(find.text('primero'), findsNothing);
  });
}
