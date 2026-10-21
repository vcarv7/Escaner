import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../data/services/scan_selection_storage_service.dart';
import '../../domain/entities/evento.dart';

/// Evento activo del operador.
///
/// La selección se guarda con el día local: al reabrir la app se mantiene el
/// mismo evento (incluido el doble) si sigue vigente la franja horaria, o se
/// resuelve por horario cuando cambió la franja o el día.
class EventoProvider extends ChangeNotifier {
  final DateTime Function() _now;
  Evento? _eventoActual;

  EventoProvider({DateTime Function()? now}) : _now = now ?? DateTime.now;

  Evento? get eventoActual => _eventoActual;
  bool get tieneEventoSeleccionado => _eventoActual != null;

  /// Restaura la selección guardada aplicando la regla de vigencia.
  ///
  /// Cualquier error de storage se considera best-effort: se registra y se cae
  /// al evento que corresponde por horario, sin romper el arranque.
  Future<void> init() async {
    final ahora = _now();
    Evento? evento;
    try {
      evento = _resolverEvento(
        await ScanSelectionStorageService.loadEvento(),
        ahora,
      );
    } catch (error) {
      debugPrint('EventoProvider: no se pudo restaurar el evento: $error');
      evento = getEventoPorHora(ahora);
    }
    _aplicar(evento);
    // La resolución por horario también se guarda: si la app se cierra y se
    // reabre después de la franja, el operador sigue con el mismo evento.
    if (evento != null) unawaited(_guardarEvento(evento));
  }

  void seleccionarEvento(Evento evento) {
    _eventoActual = evento;
    notifyListeners();
    unawaited(_guardarEvento(evento));
  }

  void limpiarEvento() {
    _eventoActual = null;
    notifyListeners();
    unawaited(_borrarEvento());
  }

  Evento? getEventoPorHora(DateTime hora) {
    final hour = hora.hour;
    if (hour >= 6 && hour < 10) return Evento.desayuno;
    if (hour >= 11 && hour < 15) return Evento.almuerzo;
    if (hour >= 18 && hour < 22) return Evento.comida;
    return null;
  }

  void autoSeleccionarEvento() {
    final evento = getEventoPorHora(_now());
    if (evento != null) {
      seleccionarEvento(evento);
    }
  }

  /// Aplica la regla de restauración:
  /// - Sin selección previa: se resuelve por horario.
  /// - Guardado de hoy y misma franja (o sin franja actual): se restaura tal
  ///   cual, conservando el doble.
  /// - Guardado de hoy con otra franja, o de otro día: gana la franja actual.
  Evento? _resolverEvento(EventoGuardado? guardado, DateTime ahora) {
    final deLaFranjaActual = getEventoPorHora(ahora);
    if (guardado == null || !guardado.esDeHoy(ahora)) {
      return deLaFranjaActual;
    }
    if (deLaFranjaActual == null) return guardado.evento;

    // Sencillo y doble comparten franja: `nombre` los agrupa (Desayuno,
    // Almuerzo, Comida) sin perder la variante elegida.
    return deLaFranjaActual.nombre == guardado.evento.nombre
        ? guardado.evento
        : deLaFranjaActual;
  }

  void _aplicar(Evento? evento) {
    if (_eventoActual == evento) return;
    _eventoActual = evento;
    notifyListeners();
  }

  Future<void> _guardarEvento(Evento evento) async {
    try {
      await ScanSelectionStorageService.saveEvento(evento, _now());
    } catch (error) {
      debugPrint('EventoProvider: no se pudo guardar el evento: $error');
    }
  }

  Future<void> _borrarEvento() async {
    try {
      await ScanSelectionStorageService.clearEvento();
    } catch (error) {
      debugPrint(
        'EventoProvider: no se pudo borrar el evento guardado: $error',
      );
    }
  }
}
