import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:escaner_1/presentation/widgets/common/akar_icon.dart';
import 'package:escaner_1/presentation/widgets/scanner/scanner_metrics_bar.dart';

void main() {
  Future<void> montar(
    WidgetTester tester, {
    required int personas,
    required int consumidas,
    required int? limite,
    VoidCallback? onEditarPlan,
    double escala = 1,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(escala)),
          child: child!,
        ),
        home: Scaffold(
          body: ScannerMetricsBar(
            personas: personas,
            consumidas: consumidas,
            limite: limite,
            onEditarPlan: onEditarPlan,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('muestra escaneados, disponibles y el total del plan', (
    tester,
  ) async {
    await montar(tester, personas: 4, consumidas: 2, limite: 20);

    expect(find.text('4'), findsOneWidget);
    expect(find.text('18'), findsOneWidget);
    expect(find.text('20'), findsOneWidget);
    expect(find.text('/20'), findsNothing);

    // Persona con check a la izquierda, cubiertos en el centro y el ícono de
    // plan de la app (Akar) en el total.
    expect(find.byIcon(Icons.how_to_reg_rounded), findsOneWidget);
    expect(find.byIcon(Icons.restaurant), findsOneWidget);
    expect(find.byType(AkarIcon), findsOneWidget);

    expect(
      find.byKey(const ValueKey('metrics_restantes_alerta')),
      findsNothing,
    );
  });

  testWidgets('quedan menos de 10: avisa en ámbar', (tester) async {
    await montar(tester, personas: 3, consumidas: 9, limite: 10);

    expect(
      find.byKey(const ValueKey('metrics_restantes_alerta')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('metrics_restantes_agotado')),
      findsNothing,
    );
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('un plan chico con menos de 10 también alerta', (tester) async {
    await montar(tester, personas: 1, consumidas: 1, limite: 5);

    expect(
      find.byKey(const ValueKey('metrics_restantes_alerta')),
      findsOneWidget,
    );
    expect(find.text('4'), findsOneWidget);
  });

  testWidgets('un plan de 11 con 8 disponibles avisa en ámbar', (tester) async {
    await montar(tester, personas: 3, consumidas: 3, limite: 11);

    expect(
      find.byKey(const ValueKey('metrics_restantes_alerta')),
      findsOneWidget,
    );
    expect(find.text('8'), findsOneWidget);
  });

  testWidgets('plan agotado: el centro avisa en rojo', (tester) async {
    await montar(tester, personas: 5, consumidas: 5, limite: 5);

    expect(
      find.byKey(const ValueKey('metrics_restantes_agotado')),
      findsOneWidget,
    );
    expect(find.text('0'), findsOneWidget);
  });

  testWidgets('sin plan lo dice y deja crear uno', (tester) async {
    await montar(
      tester,
      personas: 0,
      consumidas: 0,
      limite: null,
      onEditarPlan: () {},
    );

    expect(find.text('—'), findsOneWidget);
    expect(find.text('Sin plan'), findsOneWidget);
    expect(find.byKey(const ValueKey('metrics_plan')), findsOneWidget);
  });

  testWidgets('el bloque del plan se puede tocar con 44 dp de alto', (
    tester,
  ) async {
    var tocado = 0;
    await montar(
      tester,
      personas: 1,
      consumidas: 1,
      limite: 30,
      onEditarPlan: () => tocado++,
    );

    final bloque = find.byKey(const ValueKey('metrics_plan'));
    expect(tester.getSize(bloque).height, greaterThanOrEqualTo(44));

    await tester.tap(bloque);
    await tester.pump();
    expect(tocado, 1);
  });

  testWidgets('entra en una pantalla angosta con la escala de la app', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await montar(
      tester,
      personas: 60,
      consumidas: 5,
      limite: 120,
      onEditarPlan: () {},
      escala: 1.18,
    );

    expect(tester.takeException(), isNull);
    expect(find.text('115'), findsOneWidget);
    expect(find.text('120'), findsOneWidget);
  });
}
