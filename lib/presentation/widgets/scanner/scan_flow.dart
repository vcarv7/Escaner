import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/scan_gate.dart';
import '../../../core/utils/validation_utils.dart';
import '../../providers/evento_provider.dart';
import '../../providers/persona_provider.dart';
import '../../providers/plan_provider.dart';
import '../../providers/puerta_provider.dart';
import '../../providers/scan_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/tarjeta_provider.dart';
import '../dialogs/puerta_selector_dialog.dart';
import '../overlay/overlay_message.dart';

/// Orquesta un escaneo desde el código hasta el feedback: catálogo → evento →
/// puerta → validación → registro → sonido/tarjeta.
///
/// Los bloqueos de la interfaz (sin catálogo, evento, plan o puerta) se cortan
/// antes: la banda muestra los chips y la cámara no entrega códigos. Acá solo
/// quedan los avisos flotantes de **código inválido** y **solapín inactivo**;
/// el resto del resultado vive en la tarjeta.
Future<void> registrarScan(
  BuildContext context,
  String code, {
  bool manual = false,
  String? motivo,
}) async {
  // Un barcode puede traer espacios o saltos de línea: normalizar UNA vez
  // acá para que validación, registro y feedback usen el mismo valor.
  final codigo = code.trim().toUpperCase();

  // El escaneo necesita el catálogo local. Con la lista vacía, `processScan`
  // descartaría todo como inactivo, así que se corta antes de intentarlo.
  if (!context.read<PersonaProvider>().puedeEscanear) return;

  final eventoProvider = context.read<EventoProvider>();

  if (!eventoProvider.tieneEventoSeleccionado) {
    eventoProvider.autoSeleccionarEvento();
  }

  // Sin evento no hay aviso: la banda ya muestra el chip "Sin evento".
  if (!eventoProvider.tieneEventoSeleccionado) return;

  final puertaProvider = context.read<PuertaProvider>();
  String? puerta;

  if (puertaProvider.tienePuertaSeleccionada) {
    puerta = puertaProvider.puertaSeleccionada;
  } else {
    puerta = await PuertaSelectorDialog.show(context);
    if (puerta == null) return;
    if (!context.mounted) return;
    puertaProvider.seleccionarPuerta(puerta);
  }

  final personaProvider = context.read<PersonaProvider>();
  final provider = context.read<ScanProvider>();

  // El catálogo de tarjetas es opcional en el árbol (tests de la card): si no
  // está, el flujo se comporta como antes y todo código se busca entre las
  // personas.
  final tarjetaProvider = context.read<TarjetaProvider?>();
  final tarjeta = tarjetaProvider?.resolver(
    codigo,
    personaPorId: personaProvider.findPersonaPorId,
    personaPorCi: personaProvider.findPersonaPorCi,
  );

  // Refuerzo del bloqueo por plan: la cámara ya está apagada y el chip del
  // plan explica el motivo; un escaneo en vuelo no debe colarse.
  final planProvider = context.read<PlanProvider>();
  final eventoActual = eventoProvider.eventoActual!;
  final ahora = DateTime.now();
  final planMensaje = mensajeBloqueoPlan(
    eventoActual,
    planProvider.restantes(
      eventoActual,
      ahora,
      provider.pasesValidosLocales(eventoActual, ahora),
    ),
  );
  if (planMensaje != null) return;

  if (!ValidationUtils.isValidCode(codigo)) {
    if (!context.mounted) return;
    OverlayMessage.error(context, AppConstants.solapinInvalidoMensaje);
    return;
  }

  final outcome = provider.processScan(
    codigo,
    eventoActual,
    puerta,
    personaProvider,
    permitirDesconocido: manual,
    manual: manual,
    motivo: manual ? motivo : null,
    tarjeta: tarjeta,
  );

  _showScanFeedback(context, outcome);
}

/// Feedback posterior al escaneo.
///
/// Éxito y denegado solo actualizan la tarjeta y el sonido; el único resultado
/// que necesita un aviso flotante es el solapín inactivo, porque no crea
/// registro ni tarjeta.
///
/// El aviso no repite el código escaneado: es el código de barras privado
/// (`codigoSolapin`) y no se muestra ante el operador.
void _showScanFeedback(
  BuildContext context,
  ScanOutcome outcome,
) {
  if (!context.mounted) return;

  if (outcome == ScanOutcome.inactivo) {
    context.read<SettingsProvider>().playErrorFeedback();
    OverlayMessage.warning(context, 'Usuario Inactivo');
    return;
  }
  if (outcome == ScanOutcome.tarjetaInactiva) {
    context.read<SettingsProvider>().playErrorFeedback();
    OverlayMessage.warning(context, 'Tarjeta Inactiva');
    return;
  }
  if (outcome == ScanOutcome.invalido) return;

  if (outcome == ScanOutcome.registrado) {
    context.read<SettingsProvider>().triggerScanFeedback();
  } else {
    // Duplicado: la tarjeta muestra el denegado.
    context.read<SettingsProvider>().playErrorFeedback();
  }
}
