import 'package:material_ui/material_ui.dart';

import '../../../core/theme/scanner_theme.dart';
import '../../../domain/entities/scan_record.dart';
import 'scan_item_constants.dart';

/// Cómo entró el intento: escaneado por cámara o escrito a mano (torpedo).
///
/// Solo hay dos. Lo importado de otro equipo no es un origen distinto: es un
/// escaneo o un torpedo que llegó en el Excel, con su canal intacto.
class ScanOriginDescriptor {
  final String texto;
  final IconData icono;
  final Color fondo;
  final Color borde;
  final Color color;

  const ScanOriginDescriptor({
    required this.texto,
    required this.icono,
    required this.fondo,
    required this.borde,
    required this.color,
  });

  /// Descriptor del canal de ingreso.
  factory ScanOriginDescriptor.de(CanalIngreso canal) => switch (canal) {
    CanalIngreso.manual => ScanOriginDescriptor(
      texto: CanalIngreso.manual.displayName,
      icono: Icons.person_add_alt_1_rounded,
      fondo: ScannerTheme.warnBg,
      borde: ScannerTheme.warnBorder,
      color: ScannerTheme.warnFg,
    ),
    CanalIngreso.escaneado => ScanOriginDescriptor(
      texto: CanalIngreso.escaneado.displayName,
      icono: Icons.qr_code_scanner_rounded,
      fondo: ScannerTheme.neutralBg,
      borde: ScannerTheme.hairline,
      color: ScannerTheme.neutralFg,
    ),
  };
}

/// Origen del intento [intento]. Null cuando el registro no tiene intentos:
/// sin intento no hay canal que mostrar.
ScanOriginDescriptor? scanOriginDe(EventoScan? intento) {
  if (intento == null) return null;
  return ScanOriginDescriptor.de(intento.canal);
}

/// Chip del origen del intento: Escaneado o Torpedo. El estado del escaneo
/// manda la jerarquía; este chip explica cómo entró el pase.
class ScanOriginChip extends StatelessWidget {
  final ScanOriginDescriptor origen;

  const ScanOriginChip({super.key, required this.origen});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('scan_origen_chip'),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: origen.fondo,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: origen.borde),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(origen.icono, size: 15, color: origen.color),
          const SizedBox(width: 4),
          Text(
            origen.texto,
            maxLines: 1,
            style: TextStyle(
              color: origen.color,
              fontSize: ScanItemConstants.badgeFontSize,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}
