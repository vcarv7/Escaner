import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/route_observer.dart';
import '../../../core/utils/validation_utils.dart';
import '../overlay/overlay_message.dart';
import '../common/math_curve_loader.dart';

class ScannerWidget extends StatefulWidget {
  final void Function(String) onSolapineScanned;
  final bool enabled;
  final String? disabledMessage;

  const ScannerWidget({
    super.key,
    required this.onSolapineScanned,
    this.enabled = true,
    this.disabledMessage,
  });

  @override
  State<ScannerWidget> createState() => _ScannerWidgetState();
}

class _ScannerWidgetState extends State<ScannerWidget> with RouteAware {
  late MobileScannerController _controller;
  bool _isProcessing = false;

  /// true mientras hay un diálogo (u otra ruta) encima: la cámara se apaga y
  /// las detecciones se descartan aunque el apagado tarde un instante.
  bool _cubiertoPorRuta = false;
  Timer? _cooldownTimer;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
    );
    if (!widget.enabled) unawaited(_setCameraActive(false));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ruta = ModalRoute.of(context);
    if (ruta != null) {
      routeObserver.subscribe(this, ruta);
    }
  }

  @override
  void didUpdateWidget(covariant ScannerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled == widget.enabled) return;
    // Apagar la cámara, y no solo ignorar las detecciones, evita que el
    // operador siga creyendo que el escáner está operativo.
    unawaited(_setCameraActive(widget.enabled && !_cubiertoPorRuta));
    if (!widget.enabled) {
      _cooldownTimer?.cancel();
      // Sin setState: build() corre justo después de este método.
      _isProcessing = false;
    }
  }

  @override
  void didPushNext() {
    // Se abrió un diálogo (u otra página) encima: apagar la cámara y cortar
    // el ciclo para no registrar códigos sin intención.
    _cubiertoPorRuta = true;
    _cooldownTimer?.cancel();
    setState(() => _isProcessing = false);
    unawaited(_setCameraActive(false));
  }

  @override
  void didPopNext() {
    // Se cerró lo que estaba encima: reanudar solo si sigue habilitado.
    _cubiertoPorRuta = false;
    unawaited(_setCameraActive(widget.enabled));
  }

  /// `start()`/`stop()` hablan con el canal de la plataforma y pueden fallar
  /// si la cámara no está disponible (permisos, emulador, pruebas). Eso no debe
  /// tumbar el escáner: la guarda de `enabled` en `_handleDetect` es la que
  /// realmente decide si un código se procesa.
  ///
  /// Los pedidos se serializan y se aplica solo el último estado: cambiar de
  /// tab rápido no dispara `start()`/`stop()` concurrentes.
  bool? _estadoDeseado;
  bool _aplicandoEstado = false;

  Future<void> _setCameraActive(bool active) async {
    _estadoDeseado = active;
    if (_aplicandoEstado) return;
    _aplicandoEstado = true;
    try {
      while (_estadoDeseado != null) {
        final objetivo = _estadoDeseado!;
        _estadoDeseado = null;
        if (!mounted) return;
        try {
          if (objetivo) {
            await _controller.start();
          } else {
            await _controller.stop();
          }
        } catch (e) {
          debugPrint(
            'ScannerWidget: no se pudo ${objetivo ? 'arrancar' : 'detener'} '
            'la cámara: $e',
          );
        }
      }
    } finally {
      _aplicandoEstado = false;
    }
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    _cooldownTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _toggleTorch() async {
    try {
      await _controller.toggleTorch();
    } on MobileScannerException catch (e) {
      // Equipo sin linterna o cámara no inicializada: no debe tumbar la app.
      debugPrint('ScannerWidget: no se pudo cambiar la linterna: $e');
    }
  }

  void _handleDetect(BarcodeCapture capture) {
    if (_isProcessing) return;
    if (!widget.enabled) return;
    if (_cubiertoPorRuta) return;

    // Una captura puede traer varios barcodes (QR + código de barras): se
    // elige el primer valor usable y se prefiere uno que valide; si ninguno
    // valida, se muestra el error con el primero. Verificar ANTES de activar
    // _isProcessing evita que el escáner quede pausado permanentemente si
    // llega una captura vacía.
    String? primerValor;
    String? codigoValido;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue?.trim();
      if (value == null || value.isEmpty) continue;
      primerValor ??= value;
      if (ValidationUtils.validateCode(value) == null) {
        codigoValido = value;
        break;
      }
    }

    final rawValue = codigoValido ?? primerValor;
    if (rawValue == null) return;

    _isProcessing = true;
    setState(() {});

    final validationError = ValidationUtils.validateCode(rawValue);
    if (validationError != null) {
      OverlayMessage.error(context, validationError);
      _isProcessing = false;
      setState(() {});
      return;
    }

    widget.onSolapineScanned(rawValue);

    _cooldownTimer?.cancel();
    _cooldownTimer = Timer(AppConstants.scanCooldown, () {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenHeight = MediaQuery.of(context).size.height;

        double scannerHeight;
        if (screenHeight < 600) {
          scannerHeight = 125;
        } else if (screenHeight < 700) {
          scannerHeight = 150;
        } else if (screenHeight < 800) {
          scannerHeight = 175;
        } else {
          scannerHeight = 200;
        }

        return Container(
          height: scannerHeight,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              MobileScanner(controller: _controller, onDetect: _handleDetect),
              if (!widget.enabled)
                Container(
                  color: Colors.black.withValues(alpha: 0.75),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Center(
                    child: Semantics(
                      label: widget.disabledMessage ?? 'Escaneo deshabilitado',
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.videocam_off_outlined,
                            color: Colors.white,
                            size: 36,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            widget.disabledMessage ?? 'Escaneo deshabilitado',
                            textAlign: TextAlign.center,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              height: 1.2,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (_isProcessing)
                Container(
                  color: Colors.black.withValues(alpha: 0.5),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        MathCurveLoader.epicycloid(
                          size: 80,
                          color: Colors.white,
                          duration: const Duration(milliseconds: 1800),
                          particleCount: 60,
                          trailSpan: 0.4,
                          strokeWidth: 4,
                        ),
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
                ),
              // Linterna: esquina superior derecha del preview, la convención
              // de apps de escaneo. Se oculta si la cámara no corre o el
              // equipo no tiene linterna.
              ValueListenableBuilder<MobileScannerState>(
                valueListenable: _controller,
                builder: (context, state, _) {
                  if (!state.isRunning ||
                      state.torchState == TorchState.unavailable) {
                    return const SizedBox.shrink();
                  }
                  final encendida = state.torchState == TorchState.on;
                  return Positioned(
                    top: 8,
                    right: 8,
                    child: Semantics(
                      label: encendida
                          ? 'Apagar linterna'
                          : 'Encender linterna',
                      button: true,
                      child: Material(
                        color: Colors.black.withValues(alpha: 0.45),
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _toggleTorch,
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: Icon(
                              encendida ? Icons.flash_on : Icons.flash_off,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
