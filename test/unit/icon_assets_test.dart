import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Guard del bundle: los SVG de Akar deben estar declarados en `pubspec.yaml`
/// y llegar al asset bundle. Declarar `assets/images/` no incluye sus
/// subcarpetas, así que la franja del plan quedaba sin íconos en el teléfono
/// aunque los tests de widgets pasaran (el `SvgPicture` existe igual).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const iconos = [
    'consumidas',
    'disponibles',
    'plan',
    'download',
    'share-box',
    'cajero_barcode',
  ];

  test('los SVG de íconos están en el asset bundle', () async {
    for (final nombre in iconos) {
      final data = await rootBundle.load('assets/images/icons/$nombre.svg');
      expect(
        data.lengthInBytes,
        greaterThan(0),
        reason: 'Falta assets/images/icons/$nombre.svg en el bundle',
      );
      final texto = utf8.decode(data.buffer.asUint8List());
      expect(texto, contains('<svg'), reason: '$nombre.svg no es un SVG');
    }
  });
}
