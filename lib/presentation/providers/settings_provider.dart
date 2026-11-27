import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:vibration/vibration.dart';
import '../../domain/entities/evento.dart';
import '../../domain/entities/filtro_data.dart';
import '../../domain/entities/scan_record.dart';

// El modelo del filtro vive en domain; se re-exporta para no romper a los
// consumidores que hoy lo importan desde acá.
export '../../domain/entities/filtro_data.dart';

enum ScanFeedback { none, sound, vibration }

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

TipoDenegado? _denegadoPorNombre(String name) {
  for (final tipo in TipoDenegado.values) {
    if (tipo.name == name) return tipo;
  }
  return null;
}

CanalIngreso? _canalPorNombre(String name) {
  for (final canal in CanalIngreso.values) {
    if (canal.name == name) return canal;
  }
  return null;
}

ScanType? _credencialPorNombre(String name) {
  for (final tipo in ScanType.values) {
    if (tipo.name == name) return tipo;
  }
  return null;
}

class SettingsProvider extends ChangeNotifier {
  /// Rutas de los audios (bajo `assets/`). Hay un test que verifica que los
  /// archivos existen: un sonido renombrado o borrado dejaba el aviso en
  /// silencio (solo el beep del sistema) hasta descubrirlo en el comedor.
  static const String scanSoundAsset = 'sounds/scan_sound.mp3';
  static const String errorSoundAsset = 'sounds/error_sound.mp3';

  static const _keyScanFeedback = 'scan_feedback';
  static const _keyFiltroTipoRango = 'filtro_tipo_rango';
  static const _keyFiltroPredefinido = 'filtro_predefinido';
  static const _keyFiltroFecha = 'filtro_fecha';
  static const _keyFiltroFechaInicio = 'filtro_fecha_inicio';
  static const _keyFiltroFechaFin = 'filtro_fecha_fin';
  static const _keyFiltroEventos = 'filtro_eventos';
  static const _keyFiltroPuertas = 'filtro_puertas';
  static const _keyFiltroDenegados = 'filtro_denegados';
  static const _keyFiltroCanales = 'filtro_canales';
  static const _keyFiltroCredenciales = 'filtro_credenciales';
  static const _keyFiltroTiposTarjeta = 'filtro_tipos_tarjeta';
  // Claves viejas (un solo valor): solo se leen para migrar filtros guardados.
  static const _keyFiltroEvento = 'filtro_evento';
  static const _keyFiltroPuerta = 'filtro_puerta';

  // Por defecto suena: el escaneo exitoso se confirma sin que el operador
  // tenga que configurar nada.
  ScanFeedback _scanFeedback = ScanFeedback.sound;
  FiltroData _filtro = FiltroData(fecha: DateTime.now());
  // Se crea recién cuando hace falta (feedback = sonido): así los tests que
  // solo tocan estado no llaman al canal de plataforma de audioplayers.
  AudioPlayer? _audioPlayer;

  ScanFeedback get scanFeedback => _scanFeedback;
  FiltroData get filtro => _filtro;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final feedbackIndex =
        prefs.getInt(_keyScanFeedback) ?? ScanFeedback.sound.index;
    _scanFeedback = ScanFeedback.values[feedbackIndex.clamp(0, 2)];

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
    final denegadosGuardados =
        prefs.getStringList(_keyFiltroDenegados) ?? const [];
    final canalesGuardados =
        prefs.getStringList(_keyFiltroCanales) ?? const [];
    final credencialesGuardadas =
        prefs.getStringList(_keyFiltroCredenciales) ?? const [];
    final tiposTarjetaGuardados =
        prefs.getStringList(_keyFiltroTiposTarjeta) ?? const [];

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
      tiposDenegados: denegadosGuardados
          .map(_denegadoPorNombre)
          .whereType<TipoDenegado>()
          .toList(),
      canales:
          canalesGuardados.map(_canalPorNombre).whereType<CanalIngreso>().toList(),
      credenciales: credencialesGuardadas
          .map(_credencialPorNombre)
          .whereType<ScanType>()
          .toList(),
      tiposTarjeta: tiposTarjetaGuardados,
    );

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
    await prefs.setStringList(
        _keyFiltroDenegados, filtro.tiposDenegados.map((t) => t.name).toList());
    await prefs.setStringList(
        _keyFiltroCanales, filtro.canales.map((c) => c.name).toList());
    await prefs.setStringList(
        _keyFiltroCredenciales,
        filtro.credenciales.map((c) => c.name).toList());
    await prefs.setStringList(_keyFiltroTiposTarjeta, filtro.tiposTarjeta);
    // Claves del formato viejo: ya migradas, no dejarlas crecer.
    await prefs.remove(_keyFiltroEvento);
    await prefs.remove(_keyFiltroPuerta);
    notifyListeners();
  }

  Future<void> triggerScanFeedback() async {
    switch (_scanFeedback) {
      case ScanFeedback.sound:
        final player = _audioPlayer ??= AudioPlayer();
        await player.play(AssetSource(scanSoundAsset));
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

  /// Aviso fuerte e incondicional para accesos denegados o usuarios
  /// inactivos: sonido de error propio + vibración doble, sin depender del
  /// ajuste de feedback del operador.
  Future<void> playErrorFeedback() async {
    try {
      final player = _audioPlayer ??= AudioPlayer();
      await player.play(AssetSource(errorSoundAsset));
    } catch (_) {
      // Tests o fallo del audio propio: queda el beep del sistema como red.
      try {
        await SystemSound.play(SystemSoundType.alert);
      } catch (_) {
        // Sin canal de plataforma (tests): la vibración sigue.
      }
    }
    try {
      final hasVibrator = await Vibration.hasVibrator();
      if (hasVibrator) {
        await Vibration.vibrate(pattern: [0, 400, 150, 400]);
      }
    } catch (_) {
      // Equipo sin vibrador o canal no disponible: el sonido ya avisó.
    }
  }

  @override
  void dispose() {
    _audioPlayer?.dispose();
    super.dispose();
  }
}