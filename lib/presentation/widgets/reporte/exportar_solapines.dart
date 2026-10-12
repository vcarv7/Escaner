import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/utils/date_utils.dart' as app_date;
import '../../../data/services/excel_service.dart';
import '../../../data/services/filter_service.dart';
import '../../providers/scan_provider.dart';
import '../../providers/settings_provider.dart';
import '../overlay/overlay_message.dart';

/// Exporta a Excel la lista de accesos (los escaneos concedidos del filtro
/// activo) y la comparte.
///
/// Antes vivía en el drawer; ahora es la acción del FAB de la página Reporte.
Future<void> exportarSolapines(BuildContext context) async {
  final scanProvider = context.read<ScanProvider>();
  final settings = context.read<SettingsProvider>();
  final filtro = settings.filtro;
  final itemsFiltrados =
      FilterService.aplicarFiltros(scanProvider.records, filtro);

  if (itemsFiltrados.isEmpty) {
    if (!context.mounted) return;
    OverlayMessage.warning(context, 'No hay Solapines para exportar');
    return;
  }

  _showLoadingDialog(context);

  final bytes = await ExcelService.generateExcelBytes(itemsFiltrados);

  if (!context.mounted) return;
  Navigator.of(context).pop();

  if (bytes == null) {
    OverlayMessage.error(context, 'Error al generar Excel');
    return;
  }

  // Guardar en un directorio escribible por la app (no content:// de SAF),
  // y luego compartir con share_plus (Android 11+ no acepta File sobre
  // URIs devueltas por FilePicker.saveFile).
  final dir = await getApplicationDocumentsDirectory();
  final fileName = '${app_date.DateUtils.getListaAccesosFileName()}.xlsx';
  final filePath = '${dir.path}/$fileName';

  final success = await ExcelService.saveExcel(bytes, filePath);

  if (!context.mounted) return;
  if (success) {
    await Share.shareXFiles([XFile(filePath)], text: 'Lista de accesos exportada');
  } else {
    OverlayMessage.error(context, 'Error al guardar');
  }
}

void _showLoadingDialog(BuildContext context) {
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
                'Generando Excel...',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
