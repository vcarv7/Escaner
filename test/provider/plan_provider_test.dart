import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/presentation/providers/plan_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final dia = DateTime(2026, 10, 18);

  group('PlanProvider', () {
    test('sin plan no hay límite ni restante', () async {
      SharedPreferences.setMockInitialValues({});

      final provider = PlanProvider();
      await provider.init();

      expect(provider.limiteDe(Evento.desayuno, dia), isNull);
      expect(provider.restantes(Evento.desayuno, dia, 10), isNull);
    });

    test('definir plan y calcular el restante', () async {
      SharedPreferences.setMockInitialValues({});

      final provider = PlanProvider();
      await provider.init();
      await provider.definirPlan(Evento.desayuno, dia, 500);

      expect(provider.limiteDe(Evento.desayuno, dia), 500);
      expect(provider.restantes(Evento.desayuno, dia, 0), 500);
      expect(provider.restantes(Evento.desayuno, dia, 120), 380);
      expect(provider.restantes(Evento.desayuno, dia, 500), 0);
      // Nunca negativo, aunque el consumo supere el límite.
      expect(provider.restantes(Evento.desayuno, dia, 600), 0);
    });

    test('cada evento y cada día tienen su plan', () async {
      SharedPreferences.setMockInitialValues({});
      final ayer = dia.subtract(const Duration(days: 1));

      final provider = PlanProvider();
      await provider.init();
      await provider.definirPlan(Evento.desayuno, dia, 500);
      await provider.definirPlan(Evento.almuerzo, dia, 300);
      await provider.definirPlan(Evento.desayuno, ayer, 200);

      expect(provider.limiteDe(Evento.desayuno, dia), 500);
      expect(provider.limiteDe(Evento.almuerzo, dia), 300);
      expect(provider.limiteDe(Evento.desayuno, ayer), 200);
      expect(provider.limiteDe(Evento.desayunoDoble, dia), isNull);
    });

    test('persiste y recarga en un provider nuevo', () async {
      SharedPreferences.setMockInitialValues({});

      final provider = PlanProvider();
      await provider.init();
      await provider.definirPlan(Evento.desayuno, dia, 500);

      final provider2 = PlanProvider();
      await provider2.init();

      expect(provider2.limiteDe(Evento.desayuno, dia), 500);
    });

    test('agregar comidas suma al plan existente y persiste', () async {
      SharedPreferences.setMockInitialValues({});

      final provider = PlanProvider();
      await provider.init();
      await provider.definirPlan(Evento.desayuno, dia, 10);

      final nuevoTotal = await provider.ajustarComidas(Evento.desayuno, dia, 5);

      expect(nuevoTotal, 15);
      expect(provider.limiteDe(Evento.desayuno, dia), 15);

      final provider2 = PlanProvider();
      await provider2.init();
      expect(provider2.limiteDe(Evento.desayuno, dia), 15);
    });

    test('agregar comidas sin plan crea el plan desde cero', () async {
      SharedPreferences.setMockInitialValues({});

      final provider = PlanProvider();
      await provider.init();

      final nuevoTotal = await provider.ajustarComidas(
        Evento.desayuno,
        dia,
        500,
      );

      expect(nuevoTotal, 500);
      expect(provider.limiteDe(Evento.desayuno, dia), 500);

      final provider2 = PlanProvider();
      await provider2.init();
      expect(provider2.limiteDe(Evento.desayuno, dia), 500);
    });

    test('ajustar con delta negativo quita comidas del plan', () async {
      SharedPreferences.setMockInitialValues({});

      final provider = PlanProvider();
      await provider.init();
      await provider.definirPlan(Evento.desayuno, dia, 500);

      final nuevoTotal = await provider.ajustarComidas(
        Evento.desayuno,
        dia,
        -50,
      );

      expect(nuevoTotal, 450);
      expect(provider.limiteDe(Evento.desayuno, dia), 450);

      final provider2 = PlanProvider();
      await provider2.init();
      expect(provider2.limiteDe(Evento.desayuno, dia), 450);
    });

    test('editar el plan reemplaza el límite', () async {
      SharedPreferences.setMockInitialValues({});

      final provider = PlanProvider();
      await provider.init();
      await provider.definirPlan(Evento.desayuno, dia, 500);
      await provider.definirPlan(Evento.desayuno, dia, 650);

      expect(provider.limiteDe(Evento.desayuno, dia), 650);

      final provider2 = PlanProvider();
      await provider2.init();
      expect(provider2.limiteDe(Evento.desayuno, dia), 650);
    });
  });
}
