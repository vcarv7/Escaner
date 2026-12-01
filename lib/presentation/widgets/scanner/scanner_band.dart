import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/theme/scanner_theme.dart';
import 'scanner_viewport.dart';

/// Banda de cámara del rediseño del escáner: 160 dp, esquinas 16, marco
/// horizontal de QR con línea animada.
///
/// El marco ocupa casi todo el ancho de la banda y pinta solo tres corchetes
/// (superior izquierdo, inferior izquierdo e inferior derecho): la linterna se
/// monta dentro del marco, a ras de su esquina superior derecha.
///
/// Es solo la parte visual: el controller y el ciclo de vida los maneja
/// `ScannerWidget`, que le pasa los callbacks.
class ScannerBand extends StatefulWidget {
  final MobileScannerController controller;
  final void Function(BarcodeCapture) onDetect;

  /// false: la cámara se detiene y se muestran los chips de bloqueo.
  final bool enabled;

  /// Contenido que reemplaza la vista de cámara cuando está bloqueada. El home
  /// pasa los chips de [ScannerBlockers].
  final Widget? blockedContent;

  /// Mientras se procesa un código se muestra el loader sobre el preview.
  final bool isProcessing;

  final VoidCallback onToggleTorch;

  const ScannerBand({
    super.key,
    required this.controller,
    required this.onDetect,
    required this.enabled,
    required this.isProcessing,
    required this.onToggleTorch,
    this.blockedContent,
  });

  @override
  State<ScannerBand> createState() => _ScannerBandState();
}

class _ScannerBandState extends State<ScannerBand>
    with SingleTickerProviderStateMixin {
  late final AnimationController _beam = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _beam.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('scanner_band'),
      height: ScannerTheme.bandHeight,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(ScannerTheme.radiusCard),
        border: Border.all(color: const Color(0x991E293B)),
        boxShadow: ScannerTheme.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Fondo oscuro con los dos halos del diseño. Queda detrás del
          // preview: si la cámara aún no arrancó la banda no se ve vacía.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomLeft,
                end: Alignment.topRight,
                colors: [Color(0xFF020617), Color(0xFF0F172A), Color(0xCC1E1B4B)],
                stops: [0, 0.55, 1],
              ),
            ),
          ),
          MobileScanner(
            controller: widget.controller,
            onDetect: widget.onDetect,
          ),
          // La viñeta sube el contraste del texto y del marco sobre la imagen.
          const DecoratedBox(
            decoration: BoxDecoration(color: Color(0x47000000)),
          ),
          // Linterna y marco solo con la cámara encendida; en el bloqueo se
          // muestran los chips que explican qué falta. La linterna vive dentro
          // del marco, en su esquina superior derecha.
          if (widget.enabled)
            ScannerViewport(beam: _beam, trailing: _buildTorch()),
          if (!widget.enabled) _buildBlocked(context),
          if (widget.isProcessing) _buildProcessing(),
        ],
      ),
    );
  }

  /// Refleja el estado real de la linterna: el ícono cambia al encenderla y el
  /// botón mide 44 dp de lado.
  Widget _buildTorch() {
    return ValueListenableBuilder<MobileScannerState>(
      valueListenable: widget.controller,
      builder: (context, state, _) {
        final disponible =
            state.isRunning && state.torchState != TorchState.unavailable;
        return _TorchButton(
          encendida: state.torchState == TorchState.on,
          habilitado: disponible,
          onTap: widget.onToggleTorch,
        );
      },
    );
  }

  Widget _buildBlocked(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: const Color(0xE6000000),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Center(
          child: widget.blockedContent ?? const SizedBox.shrink(),
        ),
      ),
    );
  }

  Widget _buildProcessing() {
    return const Positioned.fill(
      child: ColoredBox(
        color: Color(0x66000000),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}

/// Botón de linterna de 44 dp: cambia de ícono y color según el estado real de
/// la cámara y se anuncia a los lectores de pantalla como interruptor.
class _TorchButton extends StatelessWidget {
  final bool encendida;
  final bool habilitado;
  final VoidCallback onTap;

  const _TorchButton({
    required this.encendida,
    required this.habilitado,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final etiqueta = encendida ? 'Apagar linterna' : 'Encender linterna';

    return Semantics(
      button: true,
      toggled: encendida,
      enabled: habilitado,
      label: etiqueta,
      child: Tooltip(
        message: etiqueta,
        child: Material(
          color: encendida ? const Color(0xE6FFFFFF) : const Color(0x8A000000),
          shape: const CircleBorder(
            side: BorderSide(color: Color(0x33FFFFFF)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const ValueKey('scanner_torch'),
            onTap: habilitado ? onTap : null,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Icon(
                encendida ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                size: 24,
                color: encendida
                    ? ScannerTheme.brand700
                    : const Color(0xE6FFFFFF),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
