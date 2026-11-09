import 'package:flutter/material.dart';

import '../../../core/theme/scanner_theme.dart';
import '../common/akar_icon.dart';

/// FAB compacto de Reporte: solo Exportar.
///
/// Es una pill de ~34 dp con ícono y texto de 12, mucho más chica que los
/// FAB extendidos anteriores, para no tapar las cards.
class ReporteExportFab extends StatelessWidget {
  final VoidCallback onPressed;

  const ReporteExportFab({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Exportar escaneos a Excel',
      child: ExcludeSemantics(
        child: Material(
          key: const ValueKey('fab_exportar'),
          color: ScannerTheme.brand700,
          elevation: 6,
          shadowColor: const Color(0x59BE123C),
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AkarIcon(
                    nombre: 'share-box',
                    tamano: 16,
                    color: Colors.white,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Exportar',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      height: 1,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
