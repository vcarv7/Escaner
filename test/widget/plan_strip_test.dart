import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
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
    String? puerta,
    Size tamano = const Size(600, 800),
  }) async {
    await tester.binding.setSurfaceSize(tamano);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ChangeNotifierProvider<PlanProvider>.value(
        value: planProvider,
        child: MaterialApp(
          home: Scaffold(
            body: PlanStrip(
              evento: evento,
              consumidas: consumidas,
              puerta: puerta,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Finder valorDe(String clave, String valor) => find.descendant(
    of: find.byKey(ValueKey(clave)),
    matching: find.text(valor),
  );

  FilledButton botonGuardar(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byKey(const ValueKey('plan_guardar')));

  testWidgets('sin evento no muestra nada', (tester) async {
    await montar(tester, evento: null);

    expect(find.byKey(const ValueKey('plan_crear')), findsNothing);
    expect(find.byKey(const ValueKey('plan_cont')), findsNothing);
  });

  testWidgets('sin plan ofrece Crear plan y lo guarda en un paso', (
    tester,
  ) async {
    await montar(tester);

    expect(find.byKey(const ValueKey('plan_crear')), findsOneWidget);
    // El botón de crear plan lleva el carrito.
    expect(find.byType(SvgPicture), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('plan_crear')));
    await tester.pumpAndSettle();

    expect(find.byType(PlanDialog), findsOneWidget);
    expect(find.text('Plan de Desayuno'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('plan_cantidad')), '500');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('plan_guardar')));
    await tester.pumpAndSettle();

    expect(planProvider.limiteDe(Evento.desayuno, DateTime.now()), 500);
    expect(valorDe('plan_cont', '0'), findsOneWidget);
    expect(valorDe('plan_disp', '500'), findsOneWidget);
    expect(valorDe('plan_total', '500'), findsOneWidget);

    // Deja correr el aviso del overlay (3 s) antes de cerrar el test.
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
  });

  testWidgets('muestra el evento, la puerta y la barra del plan', (
    tester,
  ) async {
    await planProvider.definirPlan(Evento.desayuno, DateTime.now(), 500);
    await montar(tester, consumidas: 120, puerta: '111');

    expect(find.text('Desayuno'), findsOneWidget);
    expect(find.text('111'), findsOneWidget);
    expect(find.byIcon(Icons.door_front_door), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });

  testWidgets('con plan muestra consumidas, disponibles y total y agrega '
      'comidas desde el Total', (tester) async {
    await planProvider.definirPlan(Evento.desayuno, DateTime.now(), 500);
    await montar(tester, consumidas: 120);

    expect(valorDe('plan_cont', '120'), findsOneWidget);
    expect(valorDe('plan_disp', '380'), findsOneWidget);
    expect(valorDe('plan_total', '500'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('plan_total')));
    await tester.pumpAndSettle();

    // El campo pide la cantidad a agregar, no el total: arranca vacío.
    final campo = tester.widget<TextField>(
      find.byKey(const ValueKey('plan_cantidad')),
    );
    expect(campo.controller!.text, isEmpty);
    expect(find.text('Total actual: 500 desayunos'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('plan_cantidad')), '100');
    await tester.pump();
    expect(find.text('Nuevo total: 600 desayunos'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('plan_guardar')));
    await tester.pumpAndSettle();

    expect(planProvider.limiteDe(Evento.desayuno, DateTime.now()), 600);
    expect(valorDe('plan_disp', '480'), findsOneWidget);
    expect(valorDe('plan_total', '600'), findsOneWidget);

    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
  });

  testWidgets('permite quitar comidas con un número negativo', (tester) async {
    await planProvider.definirPlan(Evento.desayuno, DateTime.now(), 500);
    await montar(tester, consumidas: 120);

    await tester.tap(find.byKey(const ValueKey('plan_total')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('plan_cantidad')), '-50');
    await tester.pump();
    expect(find.text('Nuevo total: 450 desayunos'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('plan_guardar')));
    await tester.pumpAndSettle();

    expect(planProvider.limiteDe(Evento.desayuno, DateTime.now()), 450);
    expect(valorDe('plan_disp', '330'), findsOneWidget);
    expect(valorDe('plan_total', '450'), findsOneWidget);

    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
  });

  testWidgets('solo el Total abre el editor (Cont y Disp no)', (tester) async {
    await planProvider.definirPlan(Evento.desayuno, DateTime.now(), 500);
    await montar(tester, consumidas: 120);

    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('plan_cont')),
        matching: find.text('120'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PlanDialog), findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('plan_disp')),
        matching: find.text('380'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PlanDialog), findsNothing);

    await tester.tap(find.byKey(const ValueKey('plan_total')));
    await tester.pumpAndSettle();
    expect(find.byType(PlanDialog), findsOneWidget);
  });

  testWidgets('con plan usa íconos en lugar de las palabras', (tester) async {
    await planProvider.definirPlan(Evento.desayuno, DateTime.now(), 500);
    await montar(tester, consumidas: 120);

    expect(find.byType(SvgPicture), findsNWidgets(3));
    expect(find.text('pases'), findsNothing);
    expect(find.text('restan'), findsNothing);
    expect(find.text('de'), findsNothing);
  });

  testWidgets('consumidos a la izquierda y disponibles a la derecha', (
    tester,
  ) async {
    await planProvider.definirPlan(Evento.desayuno, DateTime.now(), 500);
    await montar(tester, consumidas: 120);

    final cont = tester.getRect(find.byKey(const ValueKey('plan_cont')));
    final disp = tester.getRect(find.byKey(const ValueKey('plan_disp')));
    final barra = tester.getRect(find.byType(LinearProgressIndicator));

    // La barra queda entre los dos grupos, con ambos en su misma fila.
    expect(cont.center.dx, lessThan(barra.left));
    expect(disp.center.dx, greaterThan(barra.right));
    expect(cont.center.dy, closeTo(barra.center.dy, 8));
    expect(disp.center.dy, closeTo(barra.center.dy, 8));
  });

  testWidgets('no acepta un plan menor que lo ya escaneado', (tester) async {
    await montar(tester, consumidas: 120);

    await tester.tap(find.byKey(const ValueKey('plan_crear')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('plan_cantidad')), '100');
    await tester.pump();

    // El botón queda apagado, como "Aceptar" en evento/puerta.
    expect(botonGuardar(tester).onPressed, isNull);
    await tester.tap(find.byKey(const ValueKey('plan_guardar')));
    await tester.pumpAndSettle();

    expect(find.byType(PlanDialog), findsOneWidget);
    expect(planProvider.limiteDe(Evento.desayuno, DateTime.now()), isNull);
  });

  testWidgets('no permite quitar por debajo de lo ya escaneado', (
    tester,
  ) async {
    await planProvider.definirPlan(Evento.desayuno, DateTime.now(), 500);
    await montar(tester, consumidas: 480);

    await tester.tap(find.byKey(const ValueKey('plan_total')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('plan_cantidad')), '-50');
    await tester.pump();

    expect(botonGuardar(tester).onPressed, isNull);
    await tester.tap(find.byKey(const ValueKey('plan_guardar')));
    await tester.pumpAndSettle();

    expect(find.byType(PlanDialog), findsOneWidget);
    expect(planProvider.limiteDe(Evento.desayuno, DateTime.now()), 500);
  });

  testWidgets('no permite un plan negativo', (tester) async {
    await montar(tester);

    await tester.tap(find.byKey(const ValueKey('plan_crear')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('plan_cantidad')), '-50');
    await tester.pump();

    expect(botonGuardar(tester).onPressed, isNull);
    await tester.tap(find.byKey(const ValueKey('plan_guardar')));
    await tester.pumpAndSettle();

    expect(find.byType(PlanDialog), findsOneWidget);
    expect(planProvider.limiteDe(Evento.desayuno, DateTime.now()), isNull);
  });

  testWidgets('el botón Guardar se habilita recién con un monto válido', (
    tester,
  ) async {
    await planProvider.definirPlan(Evento.desayuno, DateTime.now(), 500);
    await montar(tester, consumidas: 120);

    await tester.tap(find.byKey(const ValueKey('plan_total')));
    await tester.pumpAndSettle();

    // Campo vacío: apagado.
    expect(botonGuardar(tester).onPressed, isNull);

    await tester.enterText(find.byKey(const ValueKey('plan_cantidad')), '100');
    await tester.pump();
    expect(botonGuardar(tester).onPressed, isNotNull);

    await tester.enterText(find.byKey(const ValueKey('plan_cantidad')), '-600');
    await tester.pump();
    expect(botonGuardar(tester).onPressed, isNull);

    await tester.enterText(find.byKey(const ValueKey('plan_cantidad')), '-50');
    await tester.pump();
    expect(botonGuardar(tester).onPressed, isNotNull);
  });

  testWidgets('con menos de 10 disponibles muestra el recuadro de alerta', (
    tester,
  ) async {
    await planProvider.definirPlan(Evento.desayuno, DateTime.now(), 100);
    await montar(tester, consumidas: 91);

    expect(valorDe('plan_disp', '9'), findsOneWidget);
    expect(find.byKey(const ValueKey('plan_disp_alerta')), findsOneWidget);
    expect(find.byKey(const ValueKey('plan_disp_agotado')), findsNothing);
  });

  testWidgets('con 10 disponibles no muestra alerta', (tester) async {
    await planProvider.definirPlan(Evento.desayuno, DateTime.now(), 100);
    await montar(tester, consumidas: 90);

    expect(valorDe('plan_disp', '10'), findsOneWidget);
    expect(find.byKey(const ValueKey('plan_disp_alerta')), findsNothing);
  });

  testWidgets('con 0 disponibles muestra el recuadro de agotado', (
    tester,
  ) async {
    await planProvider.definirPlan(Evento.desayuno, DateTime.now(), 100);
    await montar(tester, consumidas: 100);

    expect(valorDe('plan_disp', '0'), findsOneWidget);
    expect(find.byKey(const ValueKey('plan_disp_agotado')), findsOneWidget);
  });

  testWidgets('con pocos comensales lo anuncia en accesibilidad', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();

    await planProvider.definirPlan(Evento.desayuno, DateTime.now(), 100);
    await montar(tester, consumidas: 91);

    expect(
      find.bySemanticsLabel(RegExp('Quedan pocos comensales')),
      findsOneWidget,
    );

    handle.dispose();
  });

  testWidgets('la alerta entra en 320 px sin overflow', (tester) async {
    await planProvider.definirPlan(Evento.desayuno, DateTime.now(), 100);
    await montar(tester, consumidas: 91, tamano: const Size(320, 600));

    expect(find.byKey(const ValueKey('plan_disp_alerta')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
