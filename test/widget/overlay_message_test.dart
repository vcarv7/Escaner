import 'package:flutter/material.dart';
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
    expect(find.text('segundo'), findsNothing);

    await tester.tap(find.text('mostrar dos'));
    await tester.pump();
    expect(find.text('primero'), findsNothing);
    expect(find.text('segundo'), findsOneWidget);

    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
    expect(find.text('segundo'), findsNothing);
  });
}
