import 'package:flutter/material.dart';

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
///
/// [tarjetas] es cuántos accesos con tarjeta de alimentación hay en el filtro
/// activo. Solo se usa para avisar que el modelo oficial todavía no las
/// contempla; el Excel sí las incluye.
Future<FormatoExportacion?> showExportFormatSheet(
  BuildContext context, {
  int tarjetas = 0,
}) {
  return showModalBottomSheet<FormatoExportacion>(
    context: context,
    showDragHandle: true,
    builder: (_) => _ExportFormatSheet(tarjetas: tarjetas),
  );
}

class _ExportFormatSheet extends StatelessWidget {
  final int tarjetas;

  const _ExportFormatSheet({this.tarjetas = 0});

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
            if (tarjetas > 0) ...[
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: ScannerTheme.warnFg,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      tarjetas == 1
                          ? '1 acceso con tarjeta no entra al PDF oficial '
                                '(el Excel sí lo incluye).'
                          : '$tarjetas accesos con tarjeta no entran al PDF '
                                'oficial (el Excel sí los incluye).',
                      style: textTheme.bodySmall?.copyWith(
                        color: ScannerTheme.warnFg,
                      ),
                    ),
                  ),
                ],
              ),
            ],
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
