import '../../domain/entities/evento.dart';
import '../../domain/entities/filtro_data.dart';
import '../../domain/entities/hoja_torpedo.dart';
import 'date_utils.dart';

/// Nombres de archivo de la exportación de Reporte.
///
/// Se mantiene corto: fecha de hoy + evento (si hay uno) + lista de accesos.
/// Con varios eventos se usa `varios` para no alargar el nombre; el resumen
/// completo de filtros va en el encabezado del PDF.
class ExportFilenameUtils {
  ExportFilenameUtils._();

  /// `dd-MM-yyyy-[evento]-lista_de_accesos.ext`.
  static String nombreListaAccesos(
    FiltroData filtro, {
    required String extension,
  }) {
    final evento = _eventoSlug(filtro.eventos);
    final base = DateUtils.getListaAccesosFileName(evento: evento);
    return '$base.$extension';
  }

  /// `reporte-{complejo}-{comedor}-{puerta}-{evento}-{fecha}.pdf`.
  ///
  /// La plantilla oficial tiene un solo COMPLEJO / FECHA / EVENTO / PUERTA por
  /// hoja, así que un filtro que abarque varios valores produce varias hojas y
  /// el nombre cae a `varios` en las partes que no son comunes.
  static String nombreReportePdf(List<HojaTorpedo> hojas) {
    final complejo = _comun(hojas.map((hoja) => hoja.complejo)) ?? 'varios';
    final comedor = _comun(hojas.map((hoja) => hoja.comedor)) ?? 'varios';
    final puerta = _comun(hojas.map((hoja) => hoja.puerta)) ?? 'varios';
    final evento = _comun(hojas.map((hoja) => hoja.evento.displayName)) ??
        'varios';
    final fecha = _comun(hojas.map(_fechaSlug)) ?? 'varios';

    final partes = [
      'reporte',
      _slug(complejo),
      _slug(comedor),
      _slug(puerta),
      _slug(evento),
      fecha,
    ];
    return '${partes.join('-')}.pdf';
  }

  /// Valor único de la lista, o `null` si viene vacía, hay más de uno o el
  /// valor está en blanco (dato viejo sin puerta, por ejemplo).
  static String? _comun(Iterable<String> valores) {
    String? unico;
    for (final valor in valores) {
      final limpio = valor.trim();
      if (limpio.isEmpty) return null;
      if (unico == null) {
        unico = limpio;
      } else if (unico != limpio) {
        return null;
      }
    }
    return unico;
  }

  /// `yyyy-MM-dd`: la fecha del nombre es la del reporte, no la del día en que
  /// se exporta.
  static String _fechaSlug(HojaTorpedo hoja) =>
      '${hoja.fecha.year.toString().padLeft(4, '0')}-'
      '${hoja.fecha.month.toString().padLeft(2, '0')}-'
      '${hoja.fecha.day.toString().padLeft(2, '0')}';

  /// Un evento → su nombre; dos o más → `varios`; ninguno → null.
  static String? _eventoSlug(List<Evento> eventos) {
    if (eventos.isEmpty) return null;
    if (eventos.length > 1) return 'varios';
    return _slug(eventos.single.displayName);
  }

  /// Texto seguro para archivos: sin acentos, sin espacios ni barras.
  static String _slug(String value) {
    const reemplazos = {
      'á': 'a',
      'é': 'e',
      'í': 'i',
      'ó': 'o',
      'ú': 'u',
      'ü': 'u',
      'ñ': 'n',
    };

    final normalized = value
        .toLowerCase()
        .split('')
        .map((char) => reemplazos[char] ?? char)
        .join();

    return normalized
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'-+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
  }
}
