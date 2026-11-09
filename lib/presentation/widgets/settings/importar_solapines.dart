import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../data/services/excel_import_service.dart';
import '../../../data/services/json_import_service.dart';
import '../../providers/persona_provider.dart';
import '../../providers/scan_provider.dart';
import '../overlay/overlay_message.dart';

/// Importa una lista de accesos exportada por otro operador y la unifica con
/// los escaneos locales (caso de dos operadores en puertas distintas).
///
/// Vive en Configuración → Accesos. Todo offline: el archivo se elige del
/// dispositivo y se lee localmente. Las filas quedan como escaneos normales:
/// entran a la lista, a los filtros y a la exportación.
Future<void> importarSolapines(BuildContext context) async {
  FilePickerResult? picked;
  try {
    picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx', 'json'],
      withData: true,
    );
  } catch (_) {
    if (context.mounted) {
      OverlayMessage.error(context, 'No se pudo abrir el archivo');
    }
    return;
  }

  // Canceló el selector.
  if (picked == null || picked.files.isEmpty) return;

  final bytes = picked.files.first.bytes;
  if (bytes == null) {
    if (context.mounted) {
      OverlayMessage.error(context, 'No se pudo leer el archivo');
    }
    return;
  }

  final nombre = picked.files.first.name.toLowerCase();
  final parse = nombre.endsWith('.json')
      ? JsonImportService.parse(bytes)
      : ExcelImportService.parse(bytes);
  if (!context.mounted) return;

  if (parse == null) {
    OverlayMessage.error(
      context,
      'El archivo no tiene el formato de la lista de accesos',
    );
    return;
  }
  if (parse.filas.isEmpty) {
    OverlayMessage.warning(
      context,
      'El archivo no tiene accesos para importar',
    );
    return;
  }

  final resumen = context.read<ScanProvider>().applyImport(
    parse.filas,
    context.read<PersonaProvider>().findPersona,
  );
  if (!context.mounted) return;

  final partes = <String>[
    if (resumen.accesosImportados > 0)
      '${resumen.accesosImportados} accesos importados',
    if (resumen.duplicadosDenegados > 0)
      '${resumen.duplicadosDenegados} duplicados denegados',
    if (resumen.multiples > 0)
      '${resumen.multiples} ${resumen.multiples == 1 ? 'múltiple' : 'múltiples'}',
    if (resumen.cruzados > 0)
      '${resumen.cruzados} ${resumen.cruzados == 1 ? 'cruzado' : 'cruzados'}',
    if (parse.invalidas > 0) '${parse.invalidas} filas inválidas',
  ];
  // Reimportar no da altas, pero puede haber corregido estados torcidos.
  if (partes.isEmpty && resumen.huboCambios) {
    partes.add('estados actualizados');
  }
  if (partes.isEmpty) {
    OverlayMessage.warning(
      context,
      'Sin novedades: la lista ya estaba importada',
    );
    return;
  }
  OverlayMessage.success(context, partes.join(' · '));
}
