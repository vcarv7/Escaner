import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/theme/scanner_theme.dart';

/// Banda de cámara del rediseño del escáner: 160 dp, esquinas 16, marco de QR
/// con línea animada y linterna arriba a la derecha.
///
/// Es solo la parte visual: el controller y el ciclo de vida los maneja
/// `ScannerWidget`, que le pasa los callbacks.
class ScannerBand extends StatefulWidget {
  final MobileScannerController controller;
  final void Function(BarcodeCapture) onDetect;

  /// false: la cámara se tapa con el aviso de bloqueo.
  final bool enabled;
  final String? disabledMessage;

  /// Mientras se procesa un código se muestra el loader sobre el preview.
  final bool isProcessing;

  final VoidCallback onToggleTorch;

  /// Acción para resolver el bloqueo (crear plan, elegir puerta…).
  final String? blockedActionLabel;
  final VoidCallback? onBlockedAction;

  const ScannerBand({
    super.key,
    required this.controller,
    required this.onDetect,
    required this.enabled,
    required this.disabledMessage,
    required this.isProcessing,
    required this.onToggleTorch,
    this.blockedActionLabel,
    this.onBlockedAction,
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
          // Viñeta: sube el contraste del texto y del marco sobre la imagen.
          const DecoratedBox(
            decoration: BoxDecoration(color: Color(0x47000000)),
          ),
          _Viewport(beam: _beam),
          // La linterna solo tiene sentido con la cámara encendida: en el
          // bloqueo se oculta para no tapar el aviso.
          if (widget.enabled)
            Positioned(top: 8, right: 8, child: _buildTorch()),
          if (!widget.enabled) _buildDisabled(context),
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

  Widget _buildDisabled(BuildContext context) {
    final etiqueta = widget.blockedActionLabel;
    final mensaje = widget.disabledMessage ?? 'Escaneo deshabilitado';

    return Positioned.fill(
      child: Container(
        color: const Color(0xCC000000),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                label: mensaje,
                child: Text(
                  mensaje,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
                ),
              ),
              if (etiqueta != null && widget.onBlockedAction != null) ...[
                const SizedBox(height: 8),
                SizedBox(
                  height: 44,
                  child: FilledButton(
                    key: const ValueKey('scanner_band_blocked_action'),
                    onPressed: widget.onBlockedAction,
                    style: FilledButton.styleFrom(
                      backgroundColor: ScannerTheme.brand700,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      minimumSize: const Size(44, 44),
                      textStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: Text(etiqueta),
                  ),
                ),
              ],
            ],
          ),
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

/// Marco del QR centrado en la banda, con la línea que barre verticalmente y
/// la instrucción legible: 12.5 dp sobre una píldora oscura para que el texto
/// no dependa del brillo de la imagen de la cámara.
class _Viewport extends StatelessWidget {
  final Animation<double> beam;

  const _Viewport({required this.beam});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox.fromSize(
        size: ScannerTheme.viewportSize,
        child: Stack(
          children: [
            // Esquinas (16x16, borde 2) en los cuatro vértices.
            const _Corners(),
            AnimatedBuilder(
              animation: beam,
              builder: (context, _) {
                final alto = ScannerTheme.viewportSize.height;
                final y = 6 + (alto - 12) * beam.value;
                return Positioned(
                  top: y,
                  left: 6,
                  right: 6,
                  child: Container(
                    height: 2,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          ScannerTheme.brand500,
                          Colors.transparent,
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x99F43F5E),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const Align(
              alignment: Alignment.center,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color(0x80000000),
                    borderRadius: BorderRadius.all(Radius.circular(8)),
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    child: Text(
                      'Apunta al solapín',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xF2FFFFFF),
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        letterSpacing: 0.2,
                        shadows: [
                          Shadow(
                            color: Color(0xCC000000),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Corners extends StatelessWidget {
  const _Corners();

  static const double _lado = 16;
  static const Color _color = Color(0xB3FFFFFF);

  @override
  Widget build(BuildContext context) {
    const radio = Radius.circular(ScannerTheme.radiusCorner);
    return const Stack(
      children: [
        Align(
          alignment: Alignment.topLeft,
          child: _Esquina(
            top: true,
            left: true,
            radius: BorderRadius.only(topLeft: radio),
          ),
        ),
        Align(
          alignment: Alignment.topRight,
          child: _Esquina(
            top: true,
            right: true,
            radius: BorderRadius.only(topRight: radio),
          ),
        ),
        Align(
          alignment: Alignment.bottomLeft,
          child: _Esquina(
            bottom: true,
            left: true,
            radius: BorderRadius.only(bottomLeft: radio),
          ),
        ),
        Align(
          alignment: Alignment.bottomRight,
          child: _Esquina(
            bottom: true,
            right: true,
            radius: BorderRadius.only(bottomRight: radio),
          ),
        ),
      ],
    );
  }
}

/// Una esquina del marco: solo pinta los dos lados que le tocan, para que el
/// centro del viewport quede limpio.
class _Esquina extends StatelessWidget {
  final bool top;
  final bool bottom;
  final bool left;
  final bool right;
  final BorderRadius radius;

  const _Esquina({
    this.top = false,
    this.bottom = false,
    this.left = false,
    this.right = false,
    this.radius = BorderRadius.zero,
  });

  @override
  Widget build(BuildContext context) {
    const lado = BorderSide(color: _Corners._color, width: 2);
    return Container(
      width: _Corners._lado,
      height: _Corners._lado,
      decoration: BoxDecoration(
        border: Border(
          top: top ? lado : BorderSide.none,
          bottom: bottom ? lado : BorderSide.none,
          left: left ? lado : BorderSide.none,
          right: right ? lado : BorderSide.none,
        ),
        borderRadius: radius,
      ),
    );
  }
}

/// Botón de linterna de 44 dp: cambia de ícono y color según el estado real de
/// la cámara y se anuncia a los lectores de pantalla como interruptor.
class _TorchButton extends StatelessWidget {  final bool encendida;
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
