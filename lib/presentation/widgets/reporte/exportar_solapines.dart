import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/export_filename_utils.dart';
import '../../../data/services/excel_service.dart';
import '../../../data/services/export_target.dart';
import '../../../data/services/filter_service.dart';
import '../../../data/services/hoja_torpedo_builder.dart';
import '../../../data/services/pdf_service.dart';
import '../../../domain/entities/hoja_torpedo.dart';
import '../../providers/auth_provider.dart';
import '../../providers/persona_provider.dart';
import '../../providers/scan_provider.dart';
import '../../providers/settings_provider.dart';
import '../overlay/overlay_message.dart';
import 'export_format_sheet.dart';

/// Pregunta el formato y exporta la lista de accesos del filtro activo.
Future<void> elegirYExportar(BuildContext context) async {
  final formato = await showExportFormatSheet(context);
  if (formato == null || !context.mounted) return;
  await exportarSolapines(context, formato: formato);
}

/// Exporta a Excel o PDF la lista de accesos (los escaneos del filtro activo)
/// y la comparte.
Future<void> exportarSolapines(
  BuildContext context, {
  required FormatoExportacion formato,
}) async {
  final scanProvider = context.read<ScanProvider>();
  final settings = context.read<SettingsProvider>();
  final personaProvider = context.read<PersonaProvider>();
  final auth = context.read<AuthProvider>();
  final exportTarget = context.read<ExportTarget>();
  final filtro = settings.filtro;

  // El export trabaja por INTENTO, no por registro: un registro acumula todos
  // los eventos de la persona y volcarlos enteros exportaba eventos ajenos al
  // filtro (issue #82) y, con filtro de duplicados, también los pases válidos
  // (issue #83).
  final ProyeccionExport proyeccion;
  if (formato == FormatoExportacion.pdf) {
    proyeccion = ProyeccionExport.accesosOficiales;
  } else if (filtro.tiposDenegados.isEmpty) {
    proyeccion = ProyeccionExport.listaCompleta;
  } else {
    proyeccion = ProyeccionExport.soloDenegados;
  }

  final registrosFiltrados = FilterService.proyectarIntentos(
    scanProvider.records,
    filtro,
    proyeccion,
  );

  if (registrosFiltrados.isEmpty) {
    if (!context.mounted) return;
    final String mensajeVacio;
    if (filtro.tiposDenegados.isNotEmpty) {
      mensajeVacio = 'No hay duplicados para exportar';
    } else if (formato == FormatoExportacion.pdf) {
      mensajeVacio = 'No hay accesos para exportar';
    } else {
      mensajeVacio = 'No hay Solapines para exportar';
    }
    OverlayMessage.warning(context, mensajeVacio);
    return;
  }

  // La hoja oficial solo lista accesos REALES (`reserved`): un denegado no es
  // un acceso y la plantilla no tiene columna para distinguirlo. La
  // proyección deja las tuplas del filtro con todos sus intentos; el builder
  // descarta los denegados y conserva el pase válido.
  final hojas = formato == FormatoExportacion.pdf
      ? HojaTorpedoBuilder.build(
          records: registrosFiltrados,
          categoriaNombreDe: personaProvider.categoriaNombreDe,
        )
      : const <HojaTorpedo>[];

  if (formato == FormatoExportacion.pdf && hojas.isEmpty) {
    if (!context.mounted) return;
    OverlayMessage.warning(context, 'No hay accesos para exportar');
    return;
  }

  _showLoadingDialog(context, formato);

  Uint8List? bytes;
  try {
    bytes = switch (formato) {
      FormatoExportacion.excel => await ExcelService.generateExcelBytes(
        registrosFiltrados,
      ),
      FormatoExportacion.pdf => await PdfService.generatePdfBytes(
        hojas: hojas,
        cajero: auth.username ?? '',
      ),
    };
  } catch (_) {
    bytes = null;
  }

  if (!context.mounted) return;
  Navigator.of(context).pop();

  if (bytes == null) {
    OverlayMessage.error(context, 'Error al generar ${formato.label}');
    return;
  }

  final fileName = formato == FormatoExportacion.pdf
      ? ExportFilenameUtils.nombreReportePdf(hojas)
      : ExportFilenameUtils.nombreListaAccesos(
          filtro,
          extension: formato.extension,
        );

  final filePath = await exportTarget.save(bytes, fileName);

  if (!context.mounted) return;
  if (filePath != null) {
    await exportTarget.share(
      filePath,
      mimeType: formato.mimeType,
      text: formato == FormatoExportacion.pdf
          ? 'Modelo de torpedos y autorizos exportado'
          : 'Lista de accesos exportada',
    );
  } else {
    OverlayMessage.error(context, 'Error al guardar');
  }
}

void _showLoadingDialog(BuildContext context, FormatoExportacion formato) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => PopScope(
      canPop: false,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                'Generando ${formato.label}...',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
