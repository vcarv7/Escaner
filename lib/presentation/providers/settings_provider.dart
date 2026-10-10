import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:vibration/vibration.dart';
import '../../domain/entities/evento.dart';

enum ScanFeedback { none, sound, vibration }

enum TipoRangoFecha { unico, predefinido, personalizado }

enum RangoPredefinido { hoy, ayer, ultimos7, ultimos30, estaSemana, esteMes }

enum OrdenScaneados { ascendente, descendente }

// Sentinel que permite distinguir "no pasar este argumento" de "pasar null".
class _Sentinel {
  const _Sentinel();
}

const _sentinel = _Sentinel();

/// Migración del filtro viejo (un solo evento por índice) a lista de nombres.
List<String> _migrarEvento(int? index) {
  if (index == null || index < 0 || index >= Evento.values.length) {
    return const [];
  }
  return [Evento.values[index].name];
}

/// Migración del filtro viejo (una sola puerta) a lista.
List<String> _migrarPuerta(String? puerta) {
  if (puerta == null || puerta.isEmpty) return const [];
  return [puerta];
}

Evento? _eventoPorNombre(String name) {
  for (final evento in Evento.values) {
    if (evento.name == name) return evento;
  }
  return null;
}

class FiltroData {
  final DateTime fecha;
  final TipoRangoFecha tipoRango;
  final RangoPredefinido predefinido;
  final DateTime? fechaInicio;
  final DateTime? fechaFin;

  /// Eventos y puertas seleccionados. Listas vacías = sin filtro ("todos").
  final List<Evento> eventos;
  final List<String> puertas;

  FiltroData({
    required this.fecha,
    this.tipoRango = TipoRangoFecha.unico,
    this.predefinido = RangoPredefinido.hoy,
    this.fechaInicio,
    this.fechaFin,
    this.eventos = const [],
    this.puertas = const [],
  });

  // El patrón sentinel permite vaciar las listas (`copyWith(eventos: [])`) y
  // anular fechaInicio/fechaFin, distinguiéndolo de "no pasar el argumento".
  FiltroData copyWith({
    DateTime? fecha,
    TipoRangoFecha? tipoRango,
    RangoPredefinido? predefinido,
    Object? fechaInicio = _sentinel,
    Object? fechaFin = _sentinel,
    Object? eventos = _sentinel,
    Object? puertas = _sentinel,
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

class SettingsProvider extends ChangeNotifier {
  static const _keyDarkTheme = 'is_dark_theme';
  static const _keyScanFeedback = 'scan_feedback';
  static const _keyOrdenScaneados = 'orden_scaneados';
  static const _keyFiltroTipoRango = 'filtro_tipo_rango';
  static const _keyFiltroPredefinido = 'filtro_predefinido';
  static const _keyFiltroFecha = 'filtro_fecha';
  static const _keyFiltroFechaInicio = 'filtro_fecha_inicio';
  static const _keyFiltroFechaFin = 'filtro_fecha_fin';
  static const _keyFiltroEventos = 'filtro_eventos';
  static const _keyFiltroPuertas = 'filtro_puertas';
  // Claves viejas (un solo valor): solo se leen para migrar filtros guardados.
  static const _keyFiltroEvento = 'filtro_evento';
  static const _keyFiltroPuerta = 'filtro_puerta';

  bool _isDarkTheme = false;
  ScanFeedback _scanFeedback = ScanFeedback.none;
  FiltroData _filtro = FiltroData(fecha: DateTime.now());
  OrdenScaneados _ordenScaneados = OrdenScaneados.descendente;
  // Se crea recién cuando hace falta (feedback = sonido): así los tests que
  // solo tocan estado no llaman al canal de plataforma de audioplayers.
  AudioPlayer? _audioPlayer;

  bool get isDarkTheme => _isDarkTheme;
  ScanFeedback get scanFeedback => _scanFeedback;
  FiltroData get filtro => _filtro;
  OrdenScaneados get ordenScaneados => _ordenScaneados;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _isDarkTheme = prefs.getBool(_keyDarkTheme) ?? false;
    final feedbackIndex = prefs.getInt(_keyScanFeedback) ?? 0;
    _scanFeedback = ScanFeedback.values[feedbackIndex.clamp(0, 2)];
    final ordenIndex = prefs.getInt(_keyOrdenScaneados) ?? 1;
    _ordenScaneados = OrdenScaneados.values[ordenIndex.clamp(0, 1)];

    // Cargar filtro guardado
    final tipoRangoIndex = prefs.getInt(_keyFiltroTipoRango) ?? 0;
    final tipoRango = TipoRangoFecha.values[tipoRangoIndex.clamp(0, 2)];
    final predefinidoIndex = prefs.getInt(_keyFiltroPredefinido) ?? 0;
    final fechaMillis = prefs.getInt(_keyFiltroFecha);
    final fechaInicioMillis = prefs.getInt(_keyFiltroFechaInicio);
    final fechaFinMillis = prefs.getInt(_keyFiltroFechaFin);
    final eventosGuardados = prefs.getStringList(_keyFiltroEventos) ??
        _migrarEvento(prefs.getInt(_keyFiltroEvento));
    final puertasGuardadas = prefs.getStringList(_keyFiltroPuertas) ??
        _migrarPuerta(prefs.getString(_keyFiltroPuerta));

    // "Única" es rodante: arranca siempre en HOY, ignorando la fecha guardada
    // (evita que la lista quede pegada al día en que se usó el filtro por
    // última vez). Los `0` guardados por versiones viejas equivalen a null.
    _filtro = FiltroData(
      fecha: tipoRango == TipoRangoFecha.unico || fechaMillis == null
          ? DateTime.now()
          : DateTime.fromMillisecondsSinceEpoch(fechaMillis),
      tipoRango: tipoRango,
      predefinido: RangoPredefinido.values[predefinidoIndex.clamp(0, 5)],
      fechaInicio: fechaInicioMillis == null || fechaInicioMillis == 0
          ? null
          : DateTime.fromMillisecondsSinceEpoch(fechaInicioMillis),
      fechaFin: fechaFinMillis == null || fechaFinMillis == 0
          ? null
          : DateTime.fromMillisecondsSinceEpoch(fechaFinMillis),
      eventos: eventosGuardados.map(_eventoPorNombre).whereType<Evento>().toList(),
      puertas: puertasGuardadas,
    );

    notifyListeners();
  }

  Future<void> setDarkTheme(bool value) async {
    _isDarkTheme = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyDarkTheme, value);
    notifyListeners();
  }

  Future<void> setScanFeedback(ScanFeedback value) async {
    _scanFeedback = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyScanFeedback, value.index);
    notifyListeners();
  }

  Future<void> setFiltro(FiltroData filtro) async {
    _filtro = filtro;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyFiltroTipoRango, filtro.tipoRango.index);
    await prefs.setInt(_keyFiltroPredefinido, filtro.predefinido.index);
    await prefs.setInt(_keyFiltroFecha, filtro.fecha.millisecondsSinceEpoch);
    // null = clave borrada: guardar 0 lo haría pasar por una fecha epoch real.
    if (filtro.fechaInicio == null) {
      await prefs.remove(_keyFiltroFechaInicio);
    } else {
      await prefs.setInt(_keyFiltroFechaInicio, filtro.fechaInicio!.millisecondsSinceEpoch);
    }
    if (filtro.fechaFin == null) {
      await prefs.remove(_keyFiltroFechaFin);
    } else {
      await prefs.setInt(_keyFiltroFechaFin, filtro.fechaFin!.millisecondsSinceEpoch);
    }
    await prefs.setStringList(_keyFiltroEventos, filtro.eventos.map((e) => e.name).toList());
    await prefs.setStringList(_keyFiltroPuertas, filtro.puertas);
    // Claves del formato viejo: ya migradas, no dejarlas crecer.
    await prefs.remove(_keyFiltroEvento);
    await prefs.remove(_keyFiltroPuerta);
    notifyListeners();
  }

  Future<void> setOrdenScaneados(OrdenScaneados value) async {
    _ordenScaneados = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyOrdenScaneados, value.index);
    notifyListeners();
  }

  Future<void> triggerScanFeedback() async {
    switch (_scanFeedback) {
      case ScanFeedback.sound:
        final player = _audioPlayer ??= AudioPlayer();
        await player.play(AssetSource('sounds/scan_sound.mp3'));
        break;
      case ScanFeedback.vibration:
        final hasVibrator = await Vibration.hasVibrator();
        if (hasVibrator) {
          await Vibration.vibrate(duration: 100);
        }
        break;
      case ScanFeedback.none:
        break;
    }
  }

  @override
  void dispose() {
    _audioPlayer?.dispose();
    super.dispose();
  }
}