/// Motivos del ingreso manual (el "torpedo" del comedor).
///
/// Son los que se anotan en la columna MOTIVO de la hoja oficial. Los tres
/// primeros son etiquetas fijas; el cuarto no es una etiqueta: cuando el
/// operador elige "Otro" escribe el motivo, y eso es lo que se guarda y se
/// exporta.
class MotivoManual {
  const MotivoManual._();

  static const String solapinNoLegible = 'Solapín no legible';
  static const String noBaseDeDatos = 'No base de datos';
  static const String autorizo = 'Autorizo';

  /// Etiqueta del selector que abre el campo de texto libre.
  static const String otro = 'Otro';

  /// Opciones fijas del selector, en el orden en que se muestran.
  static const List<String> opcionesFijas = [
    solapinNoLegible,
    noBaseDeDatos,
    autorizo,
  ];

  /// Todas las opciones del selector, incluida la de texto libre.
  static const List<String> opciones = [...opcionesFijas, otro];
}
