import 'package:material_ui/material_ui.dart';

import '../../../core/theme/scanner_theme.dart';

/// Formato elegido para exportar la lista de accesos de Reporte.
enum FormatoExportacion {
  excel(
    'Excel',
    'xlsx',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  ),
  pdf('PDF', 'pdf', 'application/pdf');

  final String label;
  final String extension;
  final String mimeType;

  const FormatoExportacion(this.label, this.extension, this.mimeType);
}

/// Bottom sheet con las dos opciones de exportación.
Future<FormatoExportacion?> showExportFormatSheet(BuildContext context) {
  return showModalBottomSheet<FormatoExportacion>(
    context: context,
    showDragHandle: true,
    builder: (_) => const _ExportFormatSheet(),
  );
}

class _ExportFormatSheet extends StatelessWidget {
  const _ExportFormatSheet();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Exportar lista de accesos',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text('Elegí el formato del archivo', style: textTheme.bodySmall),
            const SizedBox(height: 12),
            ListTile(
              key: const ValueKey('export_excel_option'),
              contentPadding: EdgeInsets.zero,
              leading: const _FormatIcon(icon: Icons.table_chart_outlined),
              title: const Text('Excel (.xlsx)'),
              subtitle: const Text('Planilla de cálculo'),
              onTap: () => Navigator.pop(context, FormatoExportacion.excel),
            ),
            ListTile(
              key: const ValueKey('export_pdf_option'),
              contentPadding: EdgeInsets.zero,
              leading: const _FormatIcon(icon: Icons.picture_as_pdf_outlined),
              title: const Text('PDF (.pdf)'),
              subtitle: const Text('Documento para imprimir o compartir'),
              onTap: () => Navigator.pop(context, FormatoExportacion.pdf),
            ),
          ],
        ),
      ),
    );
  }
}

class _FormatIcon extends StatelessWidget {
  final IconData icon;

  const _FormatIcon({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: const BoxDecoration(
        color: ScannerTheme.brand50,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: ScannerTheme.brand700, size: 20),
    );
  }
}
