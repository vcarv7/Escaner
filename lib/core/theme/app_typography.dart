/// Escala tipográfica única de la app.
///
/// Seis pasos, sin medios puntos: un mismo tipo de texto se ve igual en todos
/// los módulos (Cajero, Reporte, Configuración y Login). El escalado del
/// sistema y el refuerzo de accesibilidad (`AppConstants.textScaleFactor`) se
/// aplican encima, en `App`.
///
/// Regla de migración: todo `fontSize` de la UI debe salir de esta lista.
/// Un valor nuevo se agrega acá, no en el widget.
class AppTypography {
  const AppTypography._();

  /// Chips, overlines y textos legales.
  static const double caption = 12;

  /// Meta: fechas, códigos, ayudas y etiquetas de sección.
  static const double meta = 14;

  /// Cuerpo: el texto base de cada pantalla y de los botones.
  static const double body = 16;

  /// Título de tarjeta o de sección.
  static const double title = 20;

  /// Encabezado de pantalla y números grandes.
  static const double headline = 24;

  /// Marca y displays.
  static const double display = 32;

  /// Pasos válidos, en orden. Sirve para tests y para revisar migraciones.
  static const List<double> steps = [caption, meta, body, title, headline, display];
}
