import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/scan_gate.dart';
import '../../../core/utils/validation_utils.dart';
import '../../../domain/entities/scan_record.dart';
import '../../providers/evento_provider.dart';
import '../../providers/persona_provider.dart';
import '../../providers/plan_provider.dart';
import '../../providers/puerta_provider.dart';
import '../../providers/scan_feedback_provider.dart';
import '../../providers/scan_provider.dart';
import '../../providers/settings_provider.dart';
import '../dialogs/puerta_selector_dialog.dart';
import '../overlay/overlay_message.dart';
import '../scan_item/scan_item_constants.dart';

/// Orquesta un escaneo desde el código hasta el feedback: catálogo → evento →
/// puerta → validación → registro → aviso. Compartido por la cámara y la
/// entrada manual: antes esto estaba duplicado en dos métodos casi idénticos
/// que solo divergían en el origen del código.
///
/// [manual] (botón Agregar Solapín) permite registrar códigos fuera del
/// catálogo: nacen con el solapín como única información.
Future<void> registrarScan(
  BuildContext context,
  String code, {
  bool manual = false,
  ScanFeedbackProvider? feedback,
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

  if (!eventoProvider.tieneEventoSeleccionado) {
    if (!context.mounted) return;
    OverlayMessage.error(context, AppConstants.sinEventoMensaje);
    return;
  }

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

  // Refuerzo del bloqueo por plan: la UI ya deshabilita la cámara y el FAB,
  // pero un escaneo en vuelo o una llamada directa no deben colarse.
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
  if (planMensaje != null) {
    if (!context.mounted) return;
    OverlayMessage.warning(context, planMensaje);
    return;
  }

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
  );

  _showScanFeedback(context, codigo, outcome, provider, feedback);
}

void _showScanFeedback(
  BuildContext context,
  String code,
  ScanOutcome outcome,
  ScanProvider provider,
  ScanFeedbackProvider? feedback,
) {
  if (!context.mounted) return;

  if (outcome == ScanOutcome.inactivo) {
    // Solapín fuera del catálogo: no se registró nada; aviso fuerte.
    context.read<SettingsProvider>().playErrorFeedback();
    _avisar(
      feedback,
      context,
      tipo: ScanFeedbackType.warning,
      titulo: 'Usuario Inactivo',
      subtitulo: code,
    );
    return;
  }
  if (outcome == ScanOutcome.invalido) return;

  // Registrado o duplicado: el registro del código existe, se resuelve por
  // código. Usar `records.last` mostraba el nombre de OTRA persona cuando el
  // solapín ya existía (los registros no se reordenan).
  final item = provider.records.firstWhere(
    (r) => r.code.toUpperCase() == code.toUpperCase(),
  );

  if (outcome == ScanOutcome.registrado) {
    context.read<SettingsProvider>().triggerScanFeedback();
    if (item.sinPersona) {
      // Ingreso manual fuera del catálogo: el solapín es lo único que hay.
      _avisar(
        feedback,
        context,
        tipo: ScanFeedbackType.success,
        titulo: item.code,
        record: item,
      );
      return;
    }
    final categoria = item.categoriaResidente == 1 ? 'Interno' : 'Externo';
    final nombre = (item.personaNombre ?? '').trim();
    // Con nombre vacío en el catálogo, mostrar el código.
    final etiqueta = nombre.isEmpty ? item.code : nombre;
    _avisar(
      feedback,
      context,
      tipo: ScanFeedbackType.success,
      titulo: etiqueta,
      subtitulo: categoria,
      record: item,
    );
  } else {
    // Solo los intentos DENEGADOS: el primer pase válido no suma, así el
    // primer denegado anuncia "1ª vez" y no "2ª". El tipo sale de la tupla
    // recién registrada: misma puerta → múltiple; otra puerta → cruzado.
    final veces = item.denegadosEnDiaDe(item.eventos.last);
    final etiqueta = ScanItemConstants.etiquetaDenegado(
      item.tiposDenegadoEnDia(item.eventos.last),
    );
    final nombre = (item.personaNombre ?? '').trim();
    final vecesTexto = '$vecesª vez';
    context.read<SettingsProvider>().playErrorFeedback();
    _avisar(
      feedback,
      context,
      tipo: ScanFeedbackType.error,
      titulo: etiqueta,
      subtitulo: nombre.isEmpty ? vecesTexto : '$nombre · $vecesTexto',
      record: item,
    );
  }
}

/// Publica el resultado al panel del visor. Sin provider (tests u otro
/// contexto) cae al toast de siempre para no perder el aviso.
void _avisar(
  ScanFeedbackProvider? feedback,
  BuildContext context, {
  required ScanFeedbackType tipo,
  required String titulo,
  String? subtitulo,
  ScanRecord? record,
}) {
  // La tarjeta del feed es el veredicto del escaneo. Un solapín inactivo no
  // genera registro, así que no tiene tarjeta: en ese único caso se muestra el
  // aviso flotante aunque exista el provider.
  if (feedback != null && record != null) {
    feedback.mostrar(
      tipo: tipo,
      titulo: titulo,
      subtitulo: subtitulo,
      record: record,
    );
    return;
  }

  final texto = subtitulo == null ? titulo : '$titulo - $subtitulo';
  if (tipo == ScanFeedbackType.success) {
    OverlayMessage.success(context, texto);
  } else if (tipo == ScanFeedbackType.warning) {
    OverlayMessage.warning(context, texto);
  } else {
    OverlayMessage.error(context, texto);
  }
}
