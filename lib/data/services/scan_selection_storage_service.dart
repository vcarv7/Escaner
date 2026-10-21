import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/evento.dart';

/// Evento elegido por el operador junto con el día local en que se eligió.
///
/// La fecha permite decidir si la selección sigue vigente al reabrir la app:
/// solo se restaura tal cual cuando corresponde al día de hoy.
class EventoGuardado {
  final Evento evento;
  final DateTime fecha;

  const EventoGuardado({required this.evento, required this.fecha});

  /// Indica si [fecha] cae en el mismo día local que [ahora].
  bool esDeHoy(DateTime ahora) =>
      fecha.year == ahora.year &&
      fecha.month == ahora.month &&
      fecha.day == ahora.day;
}

/// Persistencia de la última selección del operador: evento (con su día) y
/// puerta.
///
/// Al reabrir la app se restauran sin volver a pedirlos. La fecha se guarda
/// como `yyyy-MM-dd` en hora local para que el cambio de día no dependa de la
/// zona horaria del equipo.
class ScanSelectionStorageService {
  static const String _eventoKey = 'evento_seleccionado';
  static const String _eventoFechaKey = 'evento_seleccionado_fecha';
  static const String _puertaKey = 'puerta_seleccionada';

  /// Evento guardado con su fecha, o null si no hay selección completa o el
  /// dato guardado no se puede interpretar.
  static Future<EventoGuardado?> loadEvento() async {
    final prefs = await SharedPreferences.getInstance();
    final nombre = prefs.getString(_eventoKey);
    final fechaTexto = prefs.getString(_eventoFechaKey);
    if (nombre == null || fechaTexto == null) return null;

    final evento = Evento.values.asNameMap()[nombre];
    final fecha = DateTime.tryParse(fechaTexto);
    if (evento == null || fecha == null) return null;

    return EventoGuardado(evento: evento, fecha: fecha);
  }

  /// Guarda el evento elegido y el día local de la selección.
  static Future<void> saveEvento(Evento evento, DateTime fecha) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_eventoKey, evento.name);
    await prefs.setString(_eventoFechaKey, _formatearFecha(fecha));
  }

  /// Borra el evento y su fecha; la próxima apertura vuelve a resolver por
  /// horario.
  static Future<void> clearEvento() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_eventoKey);
    await prefs.remove(_eventoFechaKey);
  }

  /// Puerta guardada, o null si nunca se seleccionó.
  static Future<String?> loadPuerta() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_puertaKey);
  }

  /// Guarda la puerta elegida.
  static Future<void> savePuerta(String puerta) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_puertaKey, puerta);
  }

  /// Borra la puerta guardada; la próxima apertura volverá a pedirla.
  static Future<void> clearPuerta() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_puertaKey);
  }

  static String _formatearFecha(DateTime fecha) {
    final y = fecha.year.toString().padLeft(4, '0');
    final m = fecha.month.toString().padLeft(2, '0');
    final d = fecha.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
