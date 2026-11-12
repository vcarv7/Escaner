import 'package:flutter_test/flutter_test.dart';

import 'package:escaner_1/core/utils/edad_utils.dart';

/// La edad sale del CI con el MISMO criterio que el backend.
///
/// El backend lo tiene en `edad_desde_ci`
/// (`apps/reportes/services/parte_diario_service.py`), que es el que separa
/// `fam_ninos` de `fam_adultos` en el reporte diario. Los vectores de este
/// archivo son los de su propio test (`test_parte_diario_service.py`): si
/// cambian allá, tienen que cambiar acá, o la card y el reporte van a
/// discrepar sobre la misma persona.
void main() {
  // Fecha fija: los casos no dependen del reloj. El 1 de enero es el mismo
  // "hoy" que usa el test del backend.
  final hoy = DateTime(2026, 1, 1);
  final hoyNoviembre = DateTime(2026, 11, 15);

  group('edadDesdeCi', () {
    test('lee la fecha de los primeros 6 dígitos y el siglo del 7º', () {
      // 010426 + 7 (siglo 2000) = 2001-04-26.
      expect(EdadUtils.edadDesdeCi('01042670001', hoy: hoy), 24);
      // 900101 + 0 (siglo 1900) = 1990-01-01.
      expect(EdadUtils.edadDesdeCi('90010100001', hoy: hoy), 36);
    });

    test('coincide con los vectores del backend', () {
      // Los mismos casos del test del backend, con su mismo "hoy".
      expect(EdadUtils.edadDesdeCi('90010100001', hoy: hoy), 36);
      expect(EdadUtils.edadDesdeCi('50010150001', hoy: hoy), 76);
      expect(EdadUtils.edadDesdeCi('00010160001', hoy: hoy), 26);
      expect(EdadUtils.edadDesdeCi('10010180001', hoy: hoy), 16);
      expect(
        EdadUtils.edadDesdeCi('00010190001', hoy: DateTime(1900, 1, 1)),
        100,
      );
    });

    test('lee el siglo según el dígito que lo codifica', () {
      // 0-5 son los 1900, 6-8 los 2000 y 9 los 1800.
      expect(EdadUtils.edadDesdeCi('90010100001', hoy: hoy), 36);
      expect(EdadUtils.edadDesdeCi('00010160001', hoy: hoy), 26);
      expect(
        EdadUtils.edadDesdeCi('00010190001', hoy: DateTime(1900, 1, 1)),
        100,
      );
    });

    test('el cumpleaños ya pasado suma el año', () {
      // 2004-10-11: ya cumplió este mes.
      expect(
        EdadUtils.edadDesdeCi('04101168484', hoy: DateTime(2026, 10, 11)),
        22,
      );
    });

    test('el cumpleaños por venir todavía no suma', () {
      // 2004-10-11: falta un día.
      expect(
        EdadUtils.edadDesdeCi('04101168484', hoy: DateTime(2026, 10, 10)),
        21,
      );
    });

    test('lee los CI reales del catálogo', () {
      // Salen de /api/v1/base/personas/ del preview.
      expect(
        EdadUtils.edadDesdeCi('17112363717', hoy: hoyNoviembre),
        8,
        reason: '2017-11-23',
      );
      expect(
        EdadUtils.edadDesdeCi('04101168484', hoy: hoyNoviembre),
        22,
        reason: '2004-10-11',
      );
      expect(
        EdadUtils.edadDesdeCi('20021062306', hoy: hoyNoviembre),
        6,
        reason: '2020-02-10',
      );
    });

    test('no filtra la edad por rango', () {
      // El backend no pone tope: un CI de 1907 es de 119 años y se muestra.
      expect(EdadUtils.edadDesdeCi('07101651900', hoy: hoyNoviembre), 119);
      // Y el siglo 1800 tampoco se descarta.
      expect(EdadUtils.edadDesdeCi('0205229441', hoy: hoyNoviembre), 224);
    });

    test('un CI con letras y guiones se normaliza', () {
      expect(EdadUtils.edadDesdeCi('CI 010426-789', hoy: hoyNoviembre), 25);
    });

    test('un CI que no tiene 7 dígitos no da edad', () {
      expect(EdadUtils.edadDesdeCi('T172296', hoy: hoy), isNull);
      expect(EdadUtils.edadDesdeCi('010426', hoy: hoy), isNull);
      expect(EdadUtils.edadDesdeCi('', hoy: hoy), isNull);
      expect(EdadUtils.edadDesdeCi(null, hoy: hoy), isNull);
    });

    test('una fecha que no existe no da edad', () {
      // 30 de febrero.
      expect(EdadUtils.edadDesdeCi('30023060001', hoy: hoy), isNull);
      // Mes 13.
      expect(EdadUtils.edadDesdeCi('30133060001', hoy: hoy), isNull);
      // Día 0.
      expect(EdadUtils.edadDesdeCi('30000060001', hoy: hoy), isNull);
    });

    test('una fecha futura no da edad', () {
      // 2049-11-12: todavía no nació.
      expect(EdadUtils.edadDesdeCi('49111260001', hoy: hoy), isNull);
    });

    test('sin CI no hay edad', () {
      expect(EdadUtils.edadDesdeCi(null), isNull);
      expect(EdadUtils.edadDesdeCi(''), isNull);
    });
  });
}
