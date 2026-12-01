import 'package:material_ui/material_ui.dart';

import '../common/akar_icon.dart';
import '../common/siga_fab.dart';

/// FAB de Reporte: exporta los escaneos filtrados a Excel o PDF.
///
/// Mismo tamaño y estilo que el FAB del Escáner (56x56, solo ícono) para que
/// la esquina inferior derecha se vea igual en ambas pestañas.
class ReporteExportFab extends StatelessWidget {
  final VoidCallback onPressed;

  const ReporteExportFab({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SigaFab(
      key: const ValueKey('fab_exportar'),
      heroTag: 'fab_exportar',
      semanticsLabel: 'Exportar escaneos',
      onPressed: onPressed,
      icon: const AkarIcon(
        nombre: 'share-box',
        tamano: 28,
        color: Colors.white,
      ),
    );
  }
}
