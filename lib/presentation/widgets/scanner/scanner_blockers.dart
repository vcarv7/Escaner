import 'package:material_ui/material_ui.dart';

import '../../../core/theme/scanner_theme.dart';
import '../common/akar_icon.dart';

/// Un motivo que está bloqueando el escaneo y la acción que lo resuelve.
class ScannerBlocker {
  /// Ícono Material. Se ignora cuando se pasa [iconoAsset].
  final IconData? icono;

  /// Ícono de `assets/images/icons` (Akar), p. ej. `plan`. Tiene prioridad
  /// sobre [icono] para que el mismo concepto se dibuje igual en toda la app.
  final String? iconoAsset;

  final String etiqueta;

  /// Texto para lectores de pantalla, p. ej. "Ir a Configuración".
  final String semantica;
  final VoidCallback onTap;

  const ScannerBlocker({
    this.icono,
    this.iconoAsset,
    required this.etiqueta,
    required this.semantica,
    required this.onTap,
  }) : assert(
         icono != null || iconoAsset != null,
         'El bloqueo necesita icono o iconoAsset',
       );
}

/// Chips de bloqueo del escáner.
///
/// Se muestran dentro de la banda cuando la cámara está deshabilitada. Cada
/// chip es un acceso directo a resolver su causa (sincronizar, elegir evento,
/// ajustar plan o elegir puerta).
class ScannerBlockers extends StatelessWidget {
  final List<ScannerBlocker> blockers;

  const ScannerBlockers({super.key, required this.blockers});

  @override
  Widget build(BuildContext context) {
    if (blockers.isEmpty) return const SizedBox.shrink();

    return Semantics(
      container: true,
      label:
          'Escaneo bloqueado: ${blockers.map((b) => b.etiqueta).join(', ')}',
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [for (final blocker in blockers) _BlockerChip(blocker: blocker)],
      ),
    );
  }
}

class _BlockerChip extends StatelessWidget {
  final ScannerBlocker blocker;

  const _BlockerChip({required this.blocker});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: blocker.semantica,
      child: Material(
        color: ScannerTheme.dangerBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: ScannerTheme.dangerBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: blocker.onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (blocker.iconoAsset != null)
                    AkarIcon(
                      nombre: blocker.iconoAsset!,
                      tamano: 20,
                      color: ScannerTheme.dangerFg,
                    )
                  else
                    Icon(
                      blocker.icono,
                      size: 20,
                      color: ScannerTheme.dangerFg,
                    ),
                  const SizedBox(width: 6),
                  Text(
                    blocker.etiqueta,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: ScannerTheme.dangerFg,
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
