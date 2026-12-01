import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';

/// Tokens del rediseño del escáner (Stitch "SIGA - Escáner de Solapín").
///
/// Son aditivos: no reemplazan [AppTheme] todavía, así que Reporte y Ajustes
/// siguen con el tema anterior hasta que se migren. Cuando toda la app use
/// estos tokens, esta clase pasa a ser la fuente única y [AppTheme] se
/// reescribe encima.
class ScannerTheme {
  const ScannerTheme._();

  /// Fondo de la pantalla: el fondo global de la app ([AppTheme.appBackground]).
  static const Color background = AppTheme.appBackground;

  // Escala brand (rose de Tailwind).
  static const Color brand50 = Color(0xFFFFF1F2);
  static const Color brand100 = Color(0xFFFFE4E6);
  static const Color brand500 = Color(0xFFF43F5E);
  static const Color brand600 = Color(0xFFE11D48);
  static const Color brand700 = Color(0xFFBE123C);
  static const Color brand800 = Color(0xFF9F1239);

  // Texto y superficies neutras (slate).
  static const Color ink = Color(0xFF0F172A);
  static const Color inkSoft = Color(0xFF475569);
  static const Color inkMuted = Color(0xFF94A3B8);
  static const Color hairline = Color(0xFFE2E8F0);
  static const Color panel = Color(0xFFFFFFFF);

  // Estados de la decisión del escaneo.
  static const Color okBg = Color(0xFFECFDF5);
  static const Color okFg = Color(0xFF047857);
  static const Color okBorder = Color(0xFFA7F3D0);

  static const Color warnBg = Color(0xFFFFFBEB);
  static const Color warnFg = Color(0xFFB45309);
  static const Color warnBorder = Color(0xFFFDE68A);

  static const Color dangerBg = Color(0xFFFEF2F2);
  static const Color dangerFg = Color(0xFFB91C1C);
  static const Color dangerBorder = Color(0xFFFECACA);

  static const Color neutralBg = Color(0xFFF1F5F9);
  static const Color neutralFg = Color(0xFF475569);

  // Radios del diseño: tarjetas 16, barras 12, viewport 12, esquinas 6.
  static const double radiusCard = 16;
  static const double radiusBar = 12;
  static const double radiusViewport = 12;
  static const double radiusCorner = 6;

  /// Alto de la banda de cámara. 160 dp: la vista de la cámara es el elemento
  /// principal del Cajero, no una franja testigo.
  static const double bandHeight = 160;

  /// Ancho máximo del viewport del QR: el marco es horizontal y aprovecha el
  /// ancho de la banda, pero este tope evita que en tablets quede absurdo.
  static const double viewportMaxWidth = 360;

  /// Separación del viewport respecto a los bordes laterales de la banda.
  static const double viewportHorizontalInset = 16;

  /// Separación del viewport respecto a los bordes superior e inferior.
  static const double viewportVerticalInset = 12;

  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x0A0F172A),
      blurRadius: 12,
      offset: Offset(0, 2),
    ),
    BoxShadow(
      color: Color(0x050F172A),
      blurRadius: 3,
      offset: Offset(0, 1),
    ),
  ];

  static const List<BoxShadow> floatingShadow = [
    BoxShadow(
      color: Color(0x59BE123C),
      blurRadius: 24,
      spreadRadius: -4,
      offset: Offset(0, 8),
    ),
  ];
}
