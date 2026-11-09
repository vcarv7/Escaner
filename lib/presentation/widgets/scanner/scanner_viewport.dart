import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/theme/app_theme.dart';
import '../common/siga_dots_loader.dart';
import 'live_indicator.dart';
import 'scanner_band.dart';

/// Parte visual del escáner: preview de la cámara, capas de bloqueo/pausa y
/// botón de linterna.
///
/// No conoce el ciclo de vida de la cámara: recibe el controller ya creado, el
/// estado (`enabled`, `isProcessing`) y los callbacks. Así la lógica de
/// `ScannerWidget` (arrancar/parar, cooldown, rutas) queda separada del dibujo,
/// que es lo que va a cambiar en el rediseño del home.
class ScannerViewport extends StatelessWidget {
  final MobileScannerController controller;
  final void Function(BarcodeCapture) onDetect;

  /// Si es false, la cámara se ve tapada por el aviso de bloqueo.
  final bool enabled;

  /// Motivo del bloqueo. `null` usa el texto genérico.
  final String? disabledMessage;

  /// Mientras se procesa un código se tapa el preview con el loader.
  final bool isProcessing;

  final VoidCallback onToggleTorch;

  /// Ingreso manual (teclado). Si es null, el botón no se muestra; cuando el
  /// escaneo está bloqueado se dibuja deshabilitado.
  final VoidCallback? onManualEntry;

  /// Acción que resuelve el bloqueo (crear plan, elegir evento/puerta…). Se
  /// muestra como botón dentro de la tarjeta de bloqueo.
  final String? blockedActionLabel;
  final VoidCallback? onBlockedAction;

  /// Bloqueo sin tarjeta: solo el ícono de cámara bloqueada. Se usa cuando el
  /// panel ya ofrece la acción (plan sin crear o agotado).
  final bool blockedIconOnly;

  /// Alto del panel del home en reposo: el rail se centra en la franja de
  /// cámara que queda por encima.
  final double railBottom;

  /// Ocupa todo el espacio disponible (sin alto fijo ni esquinas redondeadas),
  /// para el rediseño del home donde la cámara es el fondo de la pantalla.
  final bool fullBleed;

  /// Banda compacta del rediseño (112 dp) con el marco de QR y la línea
  /// animada. Reemplaza al preview grande sin cambiar el ciclo de vida de la
  /// cámara, que sigue viviendo en `ScannerWidget`.
  final bool band;

  const ScannerViewport({
    super.key,
    required this.controller,
    required this.onDetect,
    required this.enabled,
    required this.disabledMessage,
    required this.isProcessing,
    required this.onToggleTorch,
    this.onManualEntry,
    this.blockedActionLabel,
    this.onBlockedAction,
    this.blockedIconOnly = false,
    this.railBottom = 0,
    this.fullBleed = false,
    this.band = false,
  });

  /// Alto del preview según la altura de la pantalla. Se mantiene el cálculo
  /// del diseño anterior para que esta extracción no cambie nada visualmente.
  static double heightFor(double screenHeight) {
    if (screenHeight < 600) return 125;
    if (screenHeight < 700) return 150;
    if (screenHeight < 800) return 175;
    return 200;
  }

  @override
  Widget build(BuildContext context) {
    if (band) {
      return ScannerBand(
        controller: controller,
        onDetect: onDetect,
        enabled: enabled,
        disabledMessage: disabledMessage,
        isProcessing: isProcessing,
        onToggleTorch: onToggleTorch,
        blockedActionLabel: blockedActionLabel,
        onBlockedAction: onBlockedAction,
      );
    }

    final screenHeight = MediaQuery.of(context).size.height;
    final scannerHeight = heightFor(screenHeight);

    final preview = Container(
      height: fullBleed ? null : scannerHeight,
      decoration: BoxDecoration(
        borderRadius: fullBleed ? null : BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          MobileScanner(controller: controller, onDetect: onDetect),
          if (!enabled) _buildDisabledOverlay(context),
          if (isProcessing) _buildProcessingOverlay(),
          _buildActionRail(),
        ],
      ),
    );

    if (!fullBleed) return preview;
    return SizedBox.expand(child: preview);
  }

  Widget _buildDisabledOverlay(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final etiqueta = blockedActionLabel;
    final mensaje = disabledMessage ?? 'Escaneo deshabilitado';

    if (blockedIconOnly) {
      return Positioned.fill(
        bottom: railBottom,
        child: Container(
          color: Colors.black.withValues(alpha: fullBleed ? 0.55 : 0.75),
          child: Center(
            child: Semantics(
              label: mensaje,
              child: Icon(
                Icons.videocam_off_rounded,
                color: Colors.white.withValues(alpha: 0.92),
                size: 64,
              ),
            ),
          ),
        ),
      );
    }

    return Positioned.fill(
      bottom: railBottom,
      child: Container(
        color: Colors.black.withValues(alpha: fullBleed ? 0.55 : 0.75),
        padding: EdgeInsets.fromLTRB(
          24,
          (fullBleed ? MediaQuery.of(context).padding.top : 0) + 16,
          24,
          16,
        ),
        child: Center(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Semantics(
                label: etiqueta == null ? mensaje : '$mensaje. $etiqueta',
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppTheme.warning.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.videocam_off_outlined,
                          color: AppTheme.warning,
                          size: 24,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        mensaje,
                        textAlign: TextAlign.center,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          height: 1.2,
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      if (etiqueta != null && onBlockedAction != null) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: onBlockedAction,
                            child: Text(etiqueta),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProcessingOverlay() {
    return Container(
      color: Colors.black.withValues(alpha: 0.5),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SigaDotsLoader(size: 72, color: Colors.white),
            const SizedBox(height: 8),
            const Text(
              'Escáner en pausa...',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Rail de acciones sobre la cámara: linterna y, si la página lo pide,
  /// ingreso manual. Queda por encima del panel deslizante en reposo.
  /// Fila de acciones sobre la cámara: linterna a la izquierda, indicador de
  /// estado al centro y teclado a la derecha. Con el escáner bloqueado se
  /// ocultan los botones y el indicador queda rojo.
  Widget _buildActionRail() {
    // Bloqueo con tarjeta (evento/puerta/catálogo): la tarjeta ya ocupa el
    // centro y el live quedaría encima. Solo se muestra en el bloqueo por plan
    // (icon-only) y cuando el escáner está activo.
    if (!enabled && !blockedIconOnly) return const SizedBox.shrink();

    return ValueListenableBuilder<MobileScannerState>(
      valueListenable: controller,
      builder: (context, state, _) {
        final linternaDisponible =
            enabled &&
            state.isRunning &&
            state.torchState != TorchState.unavailable;
        final encendida = state.torchState == TorchState.on;

        return Positioned(
          left: 16,
          right: 16,
          bottom: railBottom + 12,
          child: Row(
            children: [
              SizedBox(
                width: 56,
                height: 56,
                child: linternaDisponible
                    ? _GlassButton(
                        icono: encendida ? Icons.flash_on : Icons.flash_off,
                        etiqueta: encendida
                            ? 'Apagar linterna'
                            : 'Encender linterna',
                        onTap: onToggleTorch,
                      )
                    : null,
              ),
              Expanded(
                child: Center(child: LiveIndicator(active: enabled)),
              ),
              SizedBox(
                width: 56,
                height: 56,
                child: enabled && onManualEntry != null
                    ? _GlassButton(
                        icono: Icons.keyboard_alt_outlined,
                        etiqueta: 'Agregar Solapín manualmente',
                        onTap: onManualEntry,
                      )
                    : null,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Botón circular "glass" de 56 dp: el tamaño táctil que usan los operadores
/// con guantes o vista cansada.
class _GlassButton extends StatelessWidget {
  final IconData icono;
  final String etiqueta;
  final VoidCallback? onTap;

  const _GlassButton({
    required this.icono,
    required this.etiqueta,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final habilitado = onTap != null;

    return Semantics(
      label: etiqueta,
      button: true,
      enabled: habilitado,
      child: Tooltip(
        message: etiqueta,
        child: Material(
          color: Colors.black.withValues(alpha: habilitado ? 0.45 : 0.25),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 56,
              height: 56,
              child: Icon(
                icono,
                color: habilitado ? Colors.white : Colors.white54,
                size: 26,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
