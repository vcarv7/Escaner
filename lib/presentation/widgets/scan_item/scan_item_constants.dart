import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart' as app_date;
import '../../../domain/entities/evento.dart';
import '../../../domain/entities/scan_record.dart';

class ScanItemColors {
  static const Color solapine = AppTheme.primary;

  /// Azul de la paleta SIGA (chart-1). Antes era `AppTheme.secondary`, que
  /// ahora es el gris de marca: sin este color propio, "Tarjeta" perdería su
  /// identidad frente a "Solapín".
  static const Color tarjeta = Color(0xFF3B82F6);

  static const Color duplicate = Color(0xFFB71C1C);
  static const Color duplicateBackground = Color(0x33B71C1C);

  static const Color denied = Color(0xFFB71C1C);
  static const Color inactive = Color(0xFFFF9800);

  static const Color solapineBackground = Color(0x1ACC092F);
  static const Color tarjetaBackground = Color(0x1A3B82F6);

  static Color getTypeColor(bool isSolapine) {
    return isSolapine ? solapine : tarjeta;
  }

  static Color getBackgroundColor(bool isSolapine) {
    return isSolapine ? solapineBackground : tarjetaBackground;
  }
}

class ScanItemConstants {
  static const String solapineLabel = 'S';
  static const String tarjetaLabel = 'T';

  static const String solapineName = 'Solapín';
  static const String tarjetaName = 'Tarjeta';
  static const String solapinesPlural = 'Solapines';
  static const String tarjetasPlural = 'Tarjetas';
  static const String torpedoName = 'Torpedo';
  static const String torpedosPlural = 'Torpedos';

  /// Texto cuando el registro no tiene credencial visible. El código
  /// escaneado es el código de barras privado: nunca sustituye al solapín
  /// público, así que no hay número que mostrar.
  static const String sinCredencial = 'Sin solapín';

  static const double cardMargin = 12.0;
  static const double avatarRadius = 20.0;

  static const double nombreFontSize = 18.5;
  static const double infoFontSize = 14.5;
  static const double badgeFontSize = 13.5;
  static const double cardPadding = 16.0;
  static const double badgeIconSize = 52.0;

  static IconData getSolapineIcon() => Icons.tag;
  static IconData getTarjetaIcon() => Icons.credit_card;

  /// Iniciales para el badge: primera letra de cada palabra, mayúsculas,
  /// máximo 2 ("Victor Cardoso" → "VC"). Vacío si no hay nombre.
  static String inicialesDe(String nombre) {
    final partes = nombre
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (partes.isEmpty) return '';
    final iniciales = partes.map((p) => p[0]).join().toUpperCase();
    return iniciales.length > 2 ? iniciales.substring(0, 2) : iniciales;
  }

  /// Máximo de tarjetas visibles en el home: solo los últimos escaneos.
  static const int maxEscaneosVisibles = 3;

  static String formatDate(DateTime date) =>
      app_date.DateUtils.formatDate(date);

  /// Resumen hablado del conteo. Los torpedos solo se nombran cuando el
  /// llamador los incluye (su métrica se oculta si no hay ninguno).
  static String getCountText(
    int solapineCount,
    int tarjetaCount, {
    int torpedoCount = 0,
  }) {
    final partes = <String>[
      if (solapineCount > 0)
        '$solapineCount ${solapineCount == 1 ? solapineName : solapinesPlural}',
      if (tarjetaCount > 0)
        '$tarjetaCount ${tarjetaCount == 1 ? tarjetaName : tarjetasPlural}',
      if (torpedoCount > 0)
        '$torpedoCount ${torpedoCount == 1 ? torpedoName : torpedosPlural}',
    ];

    if (partes.isEmpty) return 'Sin resultados';
    if (partes.length == 1) return partes.single;
    return '${partes.sublist(0, partes.length - 1).join(', ')} y ${partes.last}';
  }

  /// Etiqueta humana del estado del escaneo.
  static String statusLabel(ScanStatus status) {
    return switch (status) {
      ScanStatus.reserved => 'Acceso Exitoso',
      ScanStatus.inactive => 'Usuario Inactivo',
      ScanStatus.denied => 'Acceso Denegado',
      ScanStatus.notReserved => 'No reservado',
    };
  }

  /// Etiqueta de un denegado según sus tipos de puerta: el nombre del tipo
  /// cuando es uno solo, "múltiple y cruzado" cuando aplican ambos, y el
  /// genérico cuando no hay datos para clasificar.
  static String etiquetaDenegado(Set<TipoDenegado> tipos) {
    if (tipos.isEmpty) return 'Acceso Denegado';
    final multiple = tipos.contains(TipoDenegado.multiple);
    final cruzado = tipos.contains(TipoDenegado.cruzado);
    if (multiple && cruzado) return 'Acceso múltiple y cruzado';
    if (multiple) return 'Acceso múltiple';
    return 'Acceso cruzado';
  }

  /// Datos de la tarjeta de alimentación en una sola línea: estado, tipo y
  /// vencimiento ("Con Acceso · Nuevo Ingreso · Vence 25/10/2026").
  ///
  /// Null en un solapín o en un ingreso manual con un código de tarjeta que no
  /// estaba en el catálogo: en esos casos no hay ninguno de los tres datos y no
  /// se inventa nada.
  static String? descripcionTarjeta(
    ScanRecord record, {
    String separador = ' · ',
  }) {
    if (!record.tieneDatosTarjeta) return null;

    final estado = (record.tarjetaEstado ?? '').trim();
    final tipo = (record.tarjetaTipo ?? '').trim();
    final vence = record.tarjetaVence;
    return [
      if (estado.isNotEmpty) estado,
      if (tipo.isNotEmpty) tipo,
      'Vence ${vence == null ? 'Sin Fecha' : app_date.DateUtils.formatDateOnly(vence)}',
    ].join(separador);
  }

  /// Etiqueta de accesibilidad de la tarjeta: persona, solapín, categoría,
  /// eventos denegados del día (con su conteo, "vez/veces"), origen del
  /// ingreso y estado. La referencia agrega su evento solo si no está ya entre
  /// los denegados.
  static String scanSemanticsLabel({
    required ScanRecord record,
    required ScanStatus statusMostrado,
    required EventoScan? referencia,
    required List<Evento> eventosFiltrados,
  }) {
    final statusText = statusLabel(statusMostrado);

    final denegados = referencia == null
        ? const <IntentoDenegado>[]
        : record.denegadosDelDia(referencia, filtro: eventosFiltrados);

    final partes = <String>[
      for (final denegado in denegados)
        '${denegado.evento.displayName} denegado ${denegado.veces} '
            '${denegado.veces == 1 ? 'vez' : 'veces'}',
    ];
    if (referencia != null &&
        !denegados.any((d) => d.evento == referencia.evento)) {
      partes.add(referencia.evento.displayName);
    }

    final eventosText = partes.isEmpty ? '' : ', ${partes.join(', ')}';
    // El origen se anuncia igual que se ve en el chip: Escaneado o Torpedo.
    final origenText = referencia == null
        ? ''
        : ', ${referencia.canal.displayName}';
    final credencial = record.type == ScanType.tarjeta ? 'tarjeta' : 'solapín';
    // Solo la credencial pública: el código escaneado (código de barras) no
    // se anuncia. Sin solapín visible, se dice que no hay.
    final visible = record.credencialVisible;
    final numero =
        visible == null ? ScanItemConstants.sinCredencial : '$credencial $visible';
    final tarjetaInfo = ScanItemConstants.descripcionTarjeta(
      record,
      separador: ', ',
    );
    final tarjetaText = tarjetaInfo == null ? '' : ', $tarjetaInfo';

    // Un ingreso manual no tiene persona: la identidad es la credencial y no
    // hay nombre ni categoría que anunciar.
    if (record.sinPersona) {
      return '$numero$tarjetaText$eventosText$origenText, $statusText';
    }

    // La categoría solo se anuncia si se conoce: en una tarjeta cuya persona no
    // está en el catálogo no se sabe, y no se inventa "Externo".
    final categoriaConocida =
        record.categoriaResidente != null || !record.esTarjeta;
    final categoriaText = categoriaConocida
        ? ', ${record.categoriaResidente == 1 ? 'Interno' : 'Externo'}'
        : '';
    final nombre = record.personaNombre?.trim();
    final nombreText = nombre == null || nombre.isEmpty ? statusText : nombre;
    return '$nombreText, $numero$tarjetaText$categoriaText'
        '$eventosText$origenText, $statusText';
  }
}
