import '../../domain/entities/evento.dart';
import '../../domain/entities/filtro_data.dart';
import '../../domain/entities/scan_record.dart';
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

  /// Resumen legible de todos los filtros para el encabezado del PDF.
  static String resumenFiltros(FiltroData filtro) {
    final fecha = filtro.fechaDisplayText.replaceAll('…', 'sin límite');
    final eventos = filtro.eventos.isEmpty
        ? 'Todos'
        : filtro.eventos.map((evento) => evento.displayName).join(', ');
    final puertas = filtro.puertas.isEmpty
        ? 'Todas'
        : filtro.puertas.join(', ');
    final denegados = filtro.tiposDenegados.isEmpty
        ? 'Todos'
        : filtro.tiposDenegados.map(_denegadoLabel).join(', ');
    final origen = filtro.canales.isEmpty
        ? 'Todos'
        : filtro.canales.map((canal) => canal.displayName).join(', ');

    return 'Fecha: $fecha | Eventos: $eventos | '
        'Puertas: $puertas | Denegados: $denegados | Origen: $origen';
  }

  static String _denegadoLabel(TipoDenegado tipo) => switch (tipo) {
    TipoDenegado.multiple => 'Múltiple',
    TipoDenegado.cruzado => 'Cruzado',
  };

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
