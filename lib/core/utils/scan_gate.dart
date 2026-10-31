import '../constants/app_constants.dart';
import '../../domain/entities/evento.dart';

/// Decide si el escaneo (cámara e ingreso manual) puede operar y, si no,
/// qué le falta al operador.
///
/// Prioridad: catálogo → evento → plan → puerta; se muestra solo la primera
/// carencia para no saturar el overlay. Con evento, puerta o plan pendientes
/// `_registrarScan` descartaría el código, por eso la UI bloquea el ingreso
/// en vez de dejar que la cámara siga detectando y perdiendo solapines.
/// Motivo del bloqueo: la UI lo usa para ofrecer la acción que lo resuelve.
enum MotivoBloqueo { catalogo, evento, plan, puerta }

class BloqueoEscaneo {
  final MotivoBloqueo motivo;
  final String mensaje;

  const BloqueoEscaneo(this.motivo, this.mensaje);
}

/// Igual que [mensajeBloqueoEscaneo] pero con el motivo tipado, para que el
/// visor pueda mostrar un botón que resuelva el bloqueo.
BloqueoEscaneo? bloqueoEscaneo({
  required bool catalogoListo,
  required bool eventoListo,
  required bool puertaLista,
  String? planMensaje,
}) {
  if (!catalogoListo) {
    return const BloqueoEscaneo(
      MotivoBloqueo.catalogo,
      AppConstants.sinPersonasMensaje,
    );
  }
  if (!eventoListo) {
    return const BloqueoEscaneo(
      MotivoBloqueo.evento,
      AppConstants.sinEventoMensaje,
    );
  }
  if (planMensaje != null) {
    return BloqueoEscaneo(MotivoBloqueo.plan, planMensaje);
  }
  if (!puertaLista) {
    return const BloqueoEscaneo(
      MotivoBloqueo.puerta,
      AppConstants.sinPuertaMensaje,
    );
  }
  return null;
}

/// Texto del bloqueo (sin motivo). Se conserva para los llamadores que solo
/// muestran el aviso.
String? mensajeBloqueoEscaneo({
  required bool catalogoListo,
  required bool eventoListo,
  required bool puertaLista,
  String? planMensaje,
}) {
  return bloqueoEscaneo(
    catalogoListo: catalogoListo,
    eventoListo: eventoListo,
    puertaLista: puertaLista,
    planMensaje: planMensaje,
  )?.mensaje;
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

