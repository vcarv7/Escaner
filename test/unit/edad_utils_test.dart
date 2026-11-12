import 'package:flutter_test/flutter_test.dart';

import 'package:escaner_1/core/utils/edad_utils.dart';

void main() {
  // Fecha fija: los casos no dependen del reloj.
  final hoy = DateTime(2026, 11, 15);

  group('edadDesdeCi', () {
    test('lee la fecha de los primeros 6 dígitos del CI', () {
      // 010426 = 2001-04-26.
      expect(EdadUtils.edadDesdeCi('010426789', hoy: hoy), 25);
    });

    test('el cumpleaños ya pasado suma el año', () {
      // 2001-11-10: ya cumplió este mes.
      expect(EdadUtils.edadDesdeCi('011110789', hoy: hoy), 25);
    });

    test('el cumpleaños por venir todavía no suma', () {
      // 2001-11-20: falta una semana.
      expect(EdadUtils.edadDesdeCi('011120789', hoy: hoy), 24);
    });

    test('un CI de 1979 se lee como siglo pasado', () {
      // 791103 = 1979-11-03.
      expect(EdadUtils.edadDesdeCi('791103456', hoy: hoy), 47);
    });

    test('un CI con letras y guiones se normaliza', () {
      expect(EdadUtils.edadDesdeCi('CI 010426-789', hoy: hoy), 25);
    });

    test('un CI de 10 dígitos se lee por la parte de la fecha', () {
      // Con un 0 adelante.
      expect(EdadUtils.edadDesdeCi('0010426789', hoy: hoy), 25);
      // Con un dígito de control al final.
      expect(EdadUtils.edadDesdeCi('0104267890', hoy: hoy), 25);
    });

    test('un CI que no tiene 9 dígitos no da edad', () {
      expect(EdadUtils.edadDesdeCi('T172296', hoy: hoy), isNull);
      expect(EdadUtils.edadDesdeCi('010426', hoy: hoy), isNull);
      expect(EdadUtils.edadDesdeCi('', hoy: hoy), isNull);
      expect(EdadUtils.edadDesdeCi(null, hoy: hoy), isNull);
    });

    test('una fecha que no existe no da edad', () {
      // 30 de febrero.
      expect(EdadUtils.edadDesdeCi('010230789', hoy: hoy), isNull);
      // Mes 13.
      expect(EdadUtils.edadDesdeCi('011330789', hoy: hoy), isNull);
      // Día 0.
      expect(EdadUtils.edadDesdeCi('010000789', hoy: hoy), isNull);
    });

    test('una edad inverosímil cae en la lectura del otro siglo', () {
      // 260101 = 2026-01-01: como menor de 15 años no se acepta, y queda
      // el CI de 1926.
      expect(EdadUtils.edadDesdeCi('260101789', hoy: hoy), 100);
    });

    test('sin CI no hay edad', () {
      expect(EdadUtils.edadDesdeCi(null), isNull);
      expect(EdadUtils.edadDesdeCi(''), isNull);
    });
  });
}
