import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:escaner_1/core/utils/text_fit_utils.dart';

void main() {
  // Mismo estilo y escala que los chips del AppBar (escala de la app 1.18).
  const estilo = TextStyle(fontSize: 20, fontWeight: FontWeight.w700);
  const scaler = TextScaler.linear(1.18);
  const pasos = [20.0, 16.0, 14.0, 12.0];

  double ancho(String texto, {double fontSize = 20}) => TextFitUtils.ancho(
        texto,
        fontSize: fontSize,
        style: estilo,
        textScaler: scaler,
      );

  group('TextFitUtils.tamañoQueCabe', () {
    test('devuelve el paso más grande cuando el texto entra', () {
      final disponible = ancho('Doble desayuno');

      final tamano = TextFitUtils.tamanoQueCabe(
        'Doble desayuno',
        anchoDisponible: disponible,
        style: estilo,
        textScaler: scaler,
        pasos: pasos,
      );

      expect(tamano, 20);
    });

    test('baja de tamaño hasta que el texto entra', () {
      final disponible = ancho('Doble desayuno') * 0.7;

      final tamano = TextFitUtils.tamanoQueCabe(
        'Doble desayuno',
        anchoDisponible: disponible,
        style: estilo,
        textScaler: scaler,
        pasos: pasos,
      );

      expect(tamano, lessThan(20));
      expect(ancho('Doble desayuno', fontSize: tamano), lessThanOrEqualTo(disponible));
    });

    test('nunca baja del último paso: el texto se recorta, no desborda', () {
      final tamano = TextFitUtils.tamanoQueCabe(
        'Doble desayuno',
        anchoDisponible: 1,
        style: estilo,
        textScaler: scaler,
        pasos: pasos,
      );

      expect(tamano, 12);
    });

    test('un texto corto se queda en el tamaño base', () {
      final tamano = TextFitUtils.tamanoQueCabe(
        '111',
        anchoDisponible: 200,
        style: estilo,
        textScaler: scaler,
        pasos: pasos,
      );

      expect(tamano, 20);
    });

    test('sin pasos devuelve el tamaño del estilo', () {
      final tamano = TextFitUtils.tamanoQueCabe(
        'Doble desayuno',
        anchoDisponible: 10,
        style: estilo,
        textScaler: scaler,
        pasos: const [],
      );

      expect(tamano, 20);
    });
  });

  group('TextFitUtils.ancho', () {
    test('la escala del sistema hace el texto más ancho', () {
      final conEscala = TextFitUtils.ancho(
        'Doble desayuno',
        fontSize: 20,
        style: estilo,
        textScaler: scaler,
      );
      final sinEscala = TextFitUtils.ancho(
        'Doble desayuno',
        fontSize: 20,
        style: estilo,
        textScaler: TextScaler.noScaling,
      );

      expect(conEscala, greaterThan(sinEscala));
    });

    test('un tamaño de letra menor ocupa menos ancho', () {
      expect(
        ancho('Doble desayuno', fontSize: 12),
        lessThan(ancho('Doble desayuno', fontSize: 20)),
      );
    });
  });
}
