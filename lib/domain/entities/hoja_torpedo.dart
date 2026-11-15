import 'evento.dart';

/// Columna de categoría de la hoja oficial "Modelo de Torpedos y Autorizos".
///
/// Cada fila cae en EXACTAMENTE una columna: el pie suma el total, así que no
/// hay filas sin clasificar. La residencia desconocida cuenta como externa,
/// igual que en el parte diario del backend.
enum TipoCategoria {
  trabajadorInterno('T.Int'),
  trabajadorExterno('T.Ext'),
  estudiante('Est'),
  nino('Niñ'),
  familiar('Fam'),
  visitante('Vis');

  /// Texto de la columna en la plantilla.
  final String etiqueta;

  const TipoCategoria(this.etiqueta);
}

/// Una fila de la hoja: un acceso real de una persona.
class FilaTorpedo {
  final String nombre;

  /// Solapín público. Nunca el código de barras privado.
  final String? solapin;

  /// Motivo del ingreso manual. Vacío en los escaneos.
  final String? motivo;

  final String area;
  final TipoCategoria categoria;

  const FilaTorpedo({
    required this.nombre,
    required this.categoria,
    this.solapin,
    this.motivo,
    this.area = '',
  });
}

/// Una hoja del modelo: un día, un evento y una puerta.
///
/// La plantilla tiene un solo FECHA / EVENTO / PUERTA en la cabecera, así que un
/// filtro que abarque varios días, eventos o puertas produce varias hojas.
class HojaTorpedo {
  final String complejo;
  final String comedor;
  final DateTime fecha;
  final Evento evento;
  final String puerta;

  /// Filas en orden cronológico, ya filtradas a accesos reales y sin
  /// duplicados por persona.
  final List<FilaTorpedo> filas;

  const HojaTorpedo({
    required this.complejo,
    required this.comedor,
    required this.fecha,
    required this.evento,
    required this.puerta,
    required this.filas,
  });

  int get total => filas.length;

  int conteo(TipoCategoria categoria) =>
      filas.where((fila) => fila.categoria == categoria).length;
}
