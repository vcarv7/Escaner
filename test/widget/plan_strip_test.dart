import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/presentation/providers/plan_provider.dart';
import 'package:escaner_1/presentation/widgets/plan/plan_dialog.dart';
import 'package:escaner_1/presentation/widgets/plan/plan_strip.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late PlanProvider planProvider;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    planProvider = PlanProvider();
    await planProvider.init();
  });

  tearDown(() {
    planProvider.dispose();
  });

  Future<void> montar(
    WidgetTester tester, {
    Evento? evento = Evento.desayuno,
    int consumidas = 0,
  }) async {
    await tester.binding.setSurfaceSize(const Size(600, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ChangeNotifierProvider<PlanProvider>.value(
        value: planProvider,
        child: MaterialApp(
          home: Scaffold(
            body: PlanStrip(evento: evento, consumidas: consumidas),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('sin evento no muestra nada', (tester) async {
    await montar(tester, evento: null);

    expect(find.byKey(const ValueKey('plan_crear')), findsNothing);
    expect(find.byKey(const ValueKey('plan_restante')), findsNothing);
  });

  testWidgets('sin plan ofrece Crear plan y lo guarda en un paso',
      (tester) async {
    await montar(tester);

    expect(find.byKey(const ValueKey('plan_crear')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('plan_crear')));
    await tester.pumpAndSettle();

    expect(find.byType(PlanDialog), findsOneWidget);
    expect(find.text('Plan de Desayuno'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('plan_cantidad')), '500');
    await tester.tap(find.byKey(const ValueKey('plan_guardar')));
    await tester.pumpAndSettle();

    expect(planProvider.limiteDe(Evento.desayuno, DateTime.now()), 500);
    expect(find.text('Cont 0'), findsOneWidget);
    expect(find.text('Disp 500'), findsOneWidget);
    expect(find.text('Total 500'), findsOneWidget);

    // Deja correr el aviso del overlay (3 s) antes de cerrar el test.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });

  testWidgets('con plan muestra Cont, Disp y Total y se edita desde el Total',
      (tester) async {
    await planProvider.definirPlan(Evento.desayuno, DateTime.now(), 500);
    await montar(tester, consumidas: 120);

    expect(find.text('Cont 120'), findsOneWidget);
    expect(find.text('Disp 380'), findsOneWidget);
    expect(find.text('Total 500'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('plan_total')));
    await tester.pumpAndSettle();

    // Precargado con el límite actual.
    expect(find.text('500'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('plan_cantidad')), '600');
    await tester.tap(find.byKey(const ValueKey('plan_guardar')));
    await tester.pumpAndSettle();

    expect(planProvider.limiteDe(Evento.desayuno, DateTime.now()), 600);
    expect(find.text('Disp 480'), findsOneWidget);
    expect(find.text('Total 600'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });

  testWidgets('solo el Total abre el editor (Cont y Disp no)', (tester) async {
    await planProvider.definirPlan(Evento.desayuno, DateTime.now(), 500);
    await montar(tester, consumidas: 120);

    await tester.tap(find.text('Cont 120'));
    await tester.pumpAndSettle();
    expect(find.byType(PlanDialog), findsNothing);

    await tester.tap(find.text('Disp 380'));
    await tester.pumpAndSettle();
    expect(find.byType(PlanDialog), findsNothing);

    await tester.tap(find.byKey(const ValueKey('plan_total')));
    await tester.pumpAndSettle();
    expect(find.byType(PlanDialog), findsOneWidget);
  });

  testWidgets('Cont a la izquierda, Disp al centro y Total a la derecha',
      (tester) async {
    await planProvider.definirPlan(Evento.desayuno, DateTime.now(), 500);
    await montar(tester, consumidas: 120);

    final cont = tester.getRect(find.text('Cont 120'));
    final disp = tester.getRect(find.text('Disp 380'));
    final total = tester.getRect(find.text('Total 500'));

    // Superficie de 600 con 16 de padding: extremos y centro exactos.
    expect(cont.left, closeTo(16, 1));
    expect(disp.center.dx, closeTo(300, 1));
    expect(total.right, closeTo(584, 1));
  });

  testWidgets('no acepta un plan menor que lo ya escaneado', (tester) async {
    await montar(tester, consumidas: 120);

    await tester.tap(find.byKey(const ValueKey('plan_crear')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('plan_cantidad')), '100');
    await tester.tap(find.byKey(const ValueKey('plan_guardar')));
    await tester.pumpAndSettle();

    expect(find.byType(PlanDialog), findsOneWidget);
    expect(
      find.text('No puede ser menor que las 120 ya escaneadas'),
      findsOneWidget,
    );
    expect(planProvider.limiteDe(Evento.desayuno, DateTime.now()), isNull);
  });
}
