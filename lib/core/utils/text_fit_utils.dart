import 'package:material_ui/material_ui.dart';

/// Ajuste de un texto a un ancho disponible.
///
/// Hay barras y listas donde el texto no puede quedar con puntos suspensivos:
/// el operador tiene que leer "Doble desayuno" entero, no "Doble desayu…".
/// En vez de recortar, se baja el tamaño de letra hasta que el texto entra.
class TextFitUtils {
  const TextFitUtils._();

  /// Mayor tamaño de [pasos] con el que [texto] cabe en [anchoDisponible].
  ///
  /// Mide con el mismo [textScaler] y el mismo [style] con los que se va a
  /// pintar, así que el tamaño devuelto es el que se ve en pantalla. Los pasos
  /// van del más grande al más pequeño.
  ///
  /// Si ninguno entra, devuelve el último paso: el texto se pinta recortado
  /// (con puntos suspensivos), nunca desbordado.
  static double tamanoQueCabe(
    String texto, {
    required double anchoDisponible,
    required TextStyle style,
    required TextScaler textScaler,
    required List<double> pasos,
  }) {
    if (pasos.isEmpty) return style.fontSize ?? 0;
    for (final paso in pasos) {
      if (_ancho(texto, style.copyWith(fontSize: paso), textScaler) <=
          anchoDisponible) {
        return paso;
      }
    }
    return pasos.last;
  }

  /// Ancho que ocupa [texto] con [style] al tamaño de letra [fontSize].
  static double ancho(
    String texto, {
    required double fontSize,
    required TextStyle style,
    required TextScaler textScaler,
  }) => _ancho(texto, style.copyWith(fontSize: fontSize), textScaler);

  static double _ancho(String texto, TextStyle style, TextScaler textScaler) {
    final painter = TextPainter(
      text: TextSpan(text: texto, style: style),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
    )..layout();
    final ancho = painter.width;
    painter.dispose();
    return ancho;
  }
}
