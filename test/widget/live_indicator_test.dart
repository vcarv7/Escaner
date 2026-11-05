import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:escaner_1/presentation/widgets/common/akar_icon.dart';
import 'package:escaner_1/presentation/widgets/scanner/live_indicator.dart';

void main() {
  Future<void> montar(WidgetTester tester, {required bool active}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: Center(child: LiveIndicator(active: active))),
      ),
    );
    await tester.pump();
  }

  BoxDecoration decoracion(WidgetTester tester) {
    final contenedor = tester.widget<Container>(
      find.byKey(const ValueKey('live_indicator')),
    );
    return contenedor.decoration! as BoxDecoration;
  }

  testWidgets('activo: 56 dp, verde brillante y con halo', (tester) async {
    final handle = tester.ensureSemantics();
    await montar(tester, active: true);

    expect(tester.getSize(find.byType(LiveIndicator)), const Size(56, 56));

    final icono = tester.widget<AkarIcon>(find.byType(AkarIcon));
    expect(icono.color, const Color(0xFF00E676));

    final deco = decoracion(tester);
    expect(deco.color, Colors.black.withValues(alpha: 0.55));
    expect(deco.border, isNotNull);
    expect(deco.boxShadow, isNotEmpty);

    expect(find.bySemanticsLabel('Escáner activo'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('detenido: rojo y sin halo', (tester) async {
    final handle = tester.ensureSemantics();
    await montar(tester, active: false);

    final icono = tester.widget<AkarIcon>(find.byType(AkarIcon));
    expect(icono.color, const Color(0xFFEF5350));

    expect(decoracion(tester).boxShadow, isNull);
    expect(find.bySemanticsLabel('Escáner detenido'), findsOneWidget);
    handle.dispose();
  });
}
