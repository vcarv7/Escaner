import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/presentation/providers/plan_provider.dart';
import 'package:escaner_1/presentation/widgets/plan/plan_dialog.dart';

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
    Evento evento = Evento.desayuno,
    int consumidas = 120,
  }) async {
    await tester.binding.setSurfaceSize(const Size(600, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ChangeNotifierProvider<PlanProvider>.value(
        value: planProvider,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: FilledButton(
                  key: const ValueKey('abrir'),
                  onPressed: () => PlanDialog.show(
                    context,
                    evento: evento,
                    consumidas: consumidas,
                  ),
                  child: const Text('Abrir'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> abrir(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('abrir')));
    await tester.pumpAndSettle();
  }

  /// Deja correr el aviso del overlay (3 s) antes de cerrar el test.
  Future<void> cerrarAviso(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
  }

  String cantidad(WidgetTester tester) => tester
      .widget<TextField>(find.byKey(const ValueKey('plan_cantidad')))
      .controller!
      .text;

  FilledButton botonGuardar(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byKey(const ValueKey('plan_guardar')));

  InkWell botonSigno(WidgetTester tester, String clave) =>
      tester.widget<InkWell>(find.byKey(ValueKey(clave)));

  testWidgets('con el signo menos, 50 pasa a -50 y resta del plan actual', (
    tester,
  ) async {
    await planProvider.definirPlan(Evento.desayuno, DateTime.now(), 500);
    await montar(tester);
    await abrir(tester);

    await tester.enterText(find.byKey(const ValueKey('plan_cantidad')), '50');
    await tester.pump();
    expect(find.text('Nuevo total: 550 desayunos'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('plan_signo_menos')));
    await tester.pump();

    // El campo queda con el signo y el total se recalcula en vivo.
    expect(cantidad(tester), '-50');
    expect(find.text('Nuevo total: 450 desayunos'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('plan_guardar')));
    await tester.pumpAndSettle();

    expect(planProvider.limiteDe(Evento.desayuno, DateTime.now()), 450);
    expect(find.byType(PlanDialog), findsNothing);

    await cerrarAviso(tester);
  });

  testWidgets('el signo menos primero y después escribir da -50', (
    tester,
  ) async {
    await planProvider.definirPlan(Evento.desayuno, DateTime.now(), 500);
    await montar(tester);
    await abrir(tester);

    await tester.tap(find.byKey(const ValueKey('plan_signo_menos')));
    await tester.pump();
    await tester.enterText(find.byKey(const ValueKey('plan_cantidad')), '-50');
    await tester.pump();

    expect(cantidad(tester), '-50');
    expect(find.text('Nuevo total: 450 desayunos'), findsOneWidget);
  });

  testWidgets('el signo más devuelve la cantidad a positiva', (tester) async {
    await planProvider.definirPlan(Evento.desayuno, DateTime.now(), 500);
    await montar(tester);
    await abrir(tester);

    await tester.enterText(find.byKey(const ValueKey('plan_cantidad')), '50');
    await tester.tap(find.byKey(const ValueKey('plan_signo_menos')));
    await tester.pump();
    expect(cantidad(tester), '-50');

    await tester.tap(find.byKey(const ValueKey('plan_signo_mas')));
    await tester.pump();

    expect(cantidad(tester), '50');
    expect(find.text('Nuevo total: 550 desayunos'), findsOneWidget);
  });

  testWidgets('los botones de signo tienen un área táctil de al menos 48 dp', (
    tester,
  ) async {
    await planProvider.definirPlan(Evento.desayuno, DateTime.now(), 500);
    await montar(tester);
    await abrir(tester);

    for (final clave in ['plan_signo_menos', 'plan_signo_mas']) {
      final tamano = tester.getSize(find.byKey(ValueKey(clave)));
      expect(tamano.width, greaterThanOrEqualTo(48), reason: clave);
      expect(tamano.height, greaterThanOrEqualTo(48), reason: clave);
    }
  });

  testWidgets('el menos se apaga cuando el plan ya está en el mínimo', (
    tester,
  ) async {
    await planProvider.definirPlan(Evento.desayuno, DateTime.now(), 100);
    await montar(tester, consumidas: 100);
    await abrir(tester);

    expect(botonSigno(tester, 'plan_signo_menos').onTap, isNull);
    expect(botonSigno(tester, 'plan_signo_mas').onTap, isNotNull);
  });

  testWidgets('al crear el plan el menos arranca apagado', (tester) async {
    await montar(tester, consumidas: 0);
    await abrir(tester);

    expect(botonSigno(tester, 'plan_signo_menos').onTap, isNull);
  });

  testWidgets('el menos sigue disponible con plan por encima del mínimo', (
    tester,
  ) async {
    await planProvider.definirPlan(Evento.desayuno, DateTime.now(), 101);
    await montar(tester, consumidas: 100);
    await abrir(tester);

    expect(botonSigno(tester, 'plan_signo_menos').onTap, isNotNull);
  });

  testWidgets('quitar por debajo de lo escaneado avisa y no deja guardar', (
    tester,
  ) async {
    await planProvider.definirPlan(Evento.desayuno, DateTime.now(), 500);
    await montar(tester, consumidas: 480);
    await abrir(tester);

    await tester.enterText(find.byKey(const ValueKey('plan_cantidad')), '50');
    await tester.tap(find.byKey(const ValueKey('plan_signo_menos')));
    await tester.pump();

    expect(find.text('Nuevo total: 450 desayunos'), findsOneWidget);
    expect(botonGuardar(tester).onPressed, isNull);
    expect(find.byKey(const ValueKey('plan_aviso')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('plan_guardar')));
    await tester.pumpAndSettle();

    expect(find.byType(PlanDialog), findsOneWidget);
    expect(planProvider.limiteDe(Evento.desayuno, DateTime.now()), 500);
  });

  testWidgets('sin dígitos el campo queda en - pero no se puede guardar', (
    tester,
  ) async {
    await planProvider.definirPlan(Evento.desayuno, DateTime.now(), 500);
    await montar(tester);
    await abrir(tester);

    await tester.tap(find.byKey(const ValueKey('plan_signo_menos')));
    await tester.pump();

    expect(cantidad(tester), '-');
    expect(botonGuardar(tester).onPressed, isNull);
  });

  testWidgets('los botones de signo se anuncian en accesibilidad', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();

    await planProvider.definirPlan(Evento.desayuno, DateTime.now(), 500);
    await montar(tester);
    await abrir(tester);

    expect(find.bySemanticsLabel('Quitar comidas'), findsOneWidget);
    expect(find.bySemanticsLabel('Agregar comidas'), findsOneWidget);

    handle.dispose();
  });

  testWidgets('el diálogo entra en 320 px sin overflow', (tester) async {
    await planProvider.definirPlan(Evento.desayuno, DateTime.now(), 500);
    await montar(tester);
    await tester.binding.setSurfaceSize(const Size(320, 640));
    await abrir(tester);

    expect(find.byType(PlanDialog), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
