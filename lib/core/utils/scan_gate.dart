import '../constants/app_constants.dart';
import '../../domain/entities/evento.dart';

/// Decide si el escaneo (cámara e ingreso manual) puede operar y, si no,
/// qué le falta al operador.
///
/// Prioridad: catálogo → evento → plan → puerta; se muestra solo la primera
/// carencia para no saturar el overlay. Con evento, puerta o plan pendientes
/// `_registrarScan` descartaría el código, por eso la UI bloquea el ingreso
/// en vez de dejar que la cámara siga detectando y perdiendo solapines.
String? mensajeBloqueoEscaneo({
  required bool catalogoListo,
  required bool eventoListo,
  required bool puertaLista,
  String? planMensaje,
}) {
  if (!catalogoListo) return AppConstants.sinPersonasMensaje;
  if (!eventoListo) return AppConstants.sinEventoMensaje;
  if (planMensaje != null) return planMensaje;
  if (!puertaLista) return AppConstants.sinPuertaMensaje;
  return null;
}

/// Mensaje de bloqueo por plan de comidas: falta crearlo, o se agotó y hay
/// que ampliarlo o cambiar de evento. null si quedan comidas (o si no hay
/// evento seleccionado: eso se bloquea antes por otra carencia).
String? mensajeBloqueoPlan(Evento? evento, int? restantes) {
  if (evento == null) return null;
  if (restantes == null) {
    return 'Crea el plan de ${evento.displayName} para escanear';
  }
  if (restantes <= 0) {
    return 'Plan de ${evento.displayName} agotado · agrega más o cambia de evento';
  }
  return null;
}

