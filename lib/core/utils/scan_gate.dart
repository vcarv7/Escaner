import '../constants/app_constants.dart';

/// Decide si el escaneo (cámara e ingreso manual) puede operar y, si no,
/// qué le falta al operador.
///
/// Prioridad: catálogo → evento → puerta; se muestra solo la primera carencia
/// para no saturar el overlay. Con evento o puerta ausentes `_registrarScan`
/// descartaría el código, por eso la UI bloquea el ingreso en vez de dejar
/// que la cámara siga detectando y perdiendo solapines.
String? mensajeBloqueoEscaneo({
  required bool catalogoListo,
  required bool eventoListo,
  required bool puertaLista,
}) {
  if (!catalogoListo) return AppConstants.sinPersonasMensaje;
  if (!eventoListo) return AppConstants.sinEventoMensaje;
  if (!puertaLista) return AppConstants.sinPuertaMensaje;
  return null;
}
