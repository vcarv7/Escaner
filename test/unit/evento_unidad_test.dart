import 'package:flutter_test/flutter_test.dart';

import 'package:escaner_1/domain/entities/evento.dart';

void main() {
  group('unidad del plan', () {
    test('singular y plural para eventos sencillos', () {
      expect(Evento.desayuno.unidadPlanPara(1), 'desayuno');
      expect(Evento.desayuno.unidadPlanPara(0), 'desayunos');
      expect(Evento.desayuno.unidadPlanPara(5), 'desayunos');

      expect(Evento.almuerzo.unidadPlanPara(1), 'almuerzo');
      expect(Evento.almuerzo.unidadPlanPara(5), 'almuerzos');

      expect(Evento.comida.unidadPlanPara(1), 'comida');
      expect(Evento.comida.unidadPlanPara(5), 'comidas');
    });

    test('los eventos dobles pluralizan las dos palabras', () {
      expect(Evento.desayunoDoble.unidadPlanPara(1), 'desayuno doble');
      expect(Evento.desayunoDoble.unidadPlanPara(2), 'desayunos dobles');

      expect(Evento.almuerzoDoble.unidadPlanPara(1), 'almuerzo doble');
      expect(Evento.almuerzoDoble.unidadPlanPara(3), 'almuerzos dobles');

      expect(Evento.comidaDoble.unidadPlanPara(1), 'comida doble');
      expect(Evento.comidaDoble.unidadPlanPara(4), 'comidas dobles');
    });

    test('el signo negativo no cambia la concordancia', () {
      expect(Evento.desayuno.unidadPlanPara(-1), 'desayuno');
      expect(Evento.desayuno.unidadPlanPara(-5), 'desayunos');
    });
  });
}
