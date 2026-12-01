import 'evento.dart';
import 'scan_record.dart';

enum TipoRangoFecha { unico, predefinido, personalizado }

enum RangoPredefinido { hoy, ayer, ultimos7, ultimos30, estaSemana, esteMes }

// Sentinel que permite distinguir "no pasar este argumento" de "pasar null".
class _Sentinel {
  const _Sentinel();
}

const _sentinel = _Sentinel();

/// Filtro de la lista de escaneos (fecha + eventos + puertas + tipo de
/// denegado + canal de ingreso + credencial). Listas vacías = sin filtro
/// ("todos").
class FiltroData {
  final DateTime fecha;
  final TipoRangoFecha tipoRango;
  final RangoPredefinido predefinido;
  final DateTime? fechaInicio;
  final DateTime? fechaFin;

  /// Eventos y puertas seleccionados. Listas vacías = sin filtro ("todos").
  final List<Evento> eventos;
  final List<String> puertas;

  /// Tipos de acceso denegado a listar (múltiple / cruzado). Vacía = sin
  /// filtro por tipo.
  final List<TipoDenegado> tiposDenegados;

  /// Canales de ingreso a listar (escaneado / manual). Vacía = sin filtro por
  /// origen.
  final List<CanalIngreso> canales;

  /// Credenciales presentadas (solapín / tarjeta). Vacía = todas.
  ///
  /// Es un filtro de dos niveles: [credenciales] responde "cómo entró" y
  /// [tiposTarjeta] responde "qué tipo de tarjeta". Los tipos son texto libre
  /// del nomenclador del servidor, no un enum: se comparan normalizados.
  final List<ScanType> credenciales;

  /// Tipos de tarjeta de alimentación a listar (nombre del nomenclador). Vacía
  /// = todos. Solo aplica cuando la tarjeta está incluida en [credenciales].
  final List<String> tiposTarjeta;

  FiltroData({
    required this.fecha,
    this.tipoRango = TipoRangoFecha.unico,
    this.predefinido = RangoPredefinido.hoy,
    this.fechaInicio,
    this.fechaFin,
    this.eventos = const [],
    this.puertas = const [],
    this.tiposDenegados = const [],
    this.canales = const [],
    this.credenciales = const [],
    this.tiposTarjeta = const [],
  });

  // El patrón sentinel permite vaciar las listas pasando una lista TIPADA,
  // p. ej. `copyWith(credenciales: <ScanType>[])`. Ojo: `copyWith(x: [])` infiere
  // `List<dynamic>` porque el parámetro es `Object?` y revienta en el cast.
  FiltroData copyWith({
    DateTime? fecha,
    TipoRangoFecha? tipoRango,
    RangoPredefinido? predefinido,
    Object? fechaInicio = _sentinel,
    Object? fechaFin = _sentinel,
    Object? eventos = _sentinel,
    Object? puertas = _sentinel,
    Object? tiposDenegados = _sentinel,
    Object? canales = _sentinel,
    Object? credenciales = _sentinel,
    Object? tiposTarjeta = _sentinel,
  }) {
    return FiltroData(
      fecha: fecha ?? this.fecha,
      tipoRango: tipoRango ?? this.tipoRango,
      predefinido: predefinido ?? this.predefinido,
      fechaInicio: identical(fechaInicio, _sentinel)
          ? this.fechaInicio
          : fechaInicio as DateTime?,
      fechaFin: identical(fechaFin, _sentinel)
          ? this.fechaFin
          : fechaFin as DateTime?,
      eventos: identical(eventos, _sentinel)
          ? this.eventos
          : eventos as List<Evento>,
      puertas: identical(puertas, _sentinel)
          ? this.puertas
          : puertas as List<String>,
      tiposDenegados: identical(tiposDenegados, _sentinel)
          ? this.tiposDenegados
          : tiposDenegados as List<TipoDenegado>,
      canales: identical(canales, _sentinel)
          ? this.canales
          : canales as List<CanalIngreso>,
      credenciales: identical(credenciales, _sentinel)
          ? this.credenciales
          : credenciales as List<ScanType>,
      tiposTarjeta: identical(tiposTarjeta, _sentinel)
          ? this.tiposTarjeta
          : tiposTarjeta as List<String>,
    );
  }

  TipoRangoFecha get tipoRangoEffective => tipoRango;

  RangoPredefinido get predefinidoEffective => predefinido;

  bool fechaEnRango(DateTime fechaItem) {
    switch (tipoRangoEffective) {
      case TipoRangoFecha.unico:
        return fechaItem.year == fecha.year &&
            fechaItem.month == fecha.month &&
            fechaItem.day == fecha.day;
      case TipoRangoFecha.predefinido:
        return _fechaEnPredefinido(fechaItem);
      case TipoRangoFecha.personalizado:
        // Cada extremo es opcional: el rango queda abierto por ese lado.
        // Sin ningún extremo no restringe (evita listas vacías fantasma).
        if (fechaInicio != null && fechaItem.isBefore(fechaInicio!)) return false;
        if (fechaFin != null && fechaItem.isAfter(fechaFin!)) return false;
        return true;
    }
  }

  bool _fechaEnPredefinido(DateTime fechaItem) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    switch (predefinidoEffective) {
      case RangoPredefinido.hoy:
        return fechaItem.year == today.year &&
            fechaItem.month == today.month &&
            fechaItem.day == today.day;
      case RangoPredefinido.ayer:
        final yesterday = today.subtract(const Duration(days: 1));
        return fechaItem.year == yesterday.year &&
            fechaItem.month == yesterday.month &&
            fechaItem.day == yesterday.day;
      case RangoPredefinido.ultimos7:
        return !fechaItem.isBefore(today.subtract(const Duration(days: 7)));
      case RangoPredefinido.ultimos30:
        return !fechaItem.isBefore(today.subtract(const Duration(days: 30)));
      case RangoPredefinido.estaSemana:
        final inicioSemana = today.subtract(Duration(days: today.weekday - 1));
        return !fechaItem.isBefore(inicioSemana);
      case RangoPredefinido.esteMes:
        final inicioMes = DateTime(today.year, today.month, 1);
        return !fechaItem.isBefore(inicioMes);
    }
  }

  String get fechaDisplayText {
    switch (tipoRangoEffective) {
      case TipoRangoFecha.unico:
        return '${fecha.day}/${fecha.month}/${fecha.year}';
      case TipoRangoFecha.predefinido:
        return _getPredefinidoText();
      case TipoRangoFecha.personalizado:
        final inicio = fechaInicio == null ? '…' : '${fechaInicio!.day}/${fechaInicio!.month}';
        final fin = fechaFin == null ? '…' : '${fechaFin!.day}/${fechaFin!.month}';
        return '$inicio - $fin';
    }
  }

  String _getPredefinidoText() {
    switch (predefinidoEffective) {
      case RangoPredefinido.hoy:
        return 'Hoy';
      case RangoPredefinido.ayer:
        return 'Ayer';
      case RangoPredefinido.ultimos7:
        return 'Últimos 7 días';
      case RangoPredefinido.ultimos30:
        return 'Últimos 30 días';
      case RangoPredefinido.estaSemana:
        return 'Esta semana';
      case RangoPredefinido.esteMes:
        return 'Este mes';
    }
  }
}
