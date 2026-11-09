import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/route_observer.dart';
import '../../../core/utils/validation_utils.dart';
import '../overlay/overlay_message.dart';
import 'scanner_viewport.dart';

class ScannerWidget extends StatefulWidget {
  final void Function(String) onSolapineScanned;
  final bool enabled;
  final String? disabledMessage;

  /// Ocupa toda la pantalla (home rediseñado) en vez del preview compacto.
  final bool fullBleed;

  /// Banda compacta del rediseño: la cámara vive en una franja de 112 dp en
  /// lugar de cubrir la pantalla.
  final bool band;

  /// Ingreso manual desde el rail de acciones; null lo oculta.
  final VoidCallback? onManualEntry;

  /// Acción y etiqueta para resolver el bloqueo desde la tarjeta del visor.
  final String? blockedActionLabel;
  final VoidCallback? onBlockedAction;

  /// Bloqueo por plan: solo el ícono, sin tarjeta (el panel ya trae la acción).
  final bool blockedIconOnly;

  /// Alto del panel del home: el rail se centra por encima de él.
  final double railBottom;

  const ScannerWidget({
    super.key,
    required this.onSolapineScanned,
    this.enabled = true,
    this.disabledMessage,
    this.fullBleed = false,
    this.band = false,
    this.onManualEntry,
    this.blockedActionLabel,
    this.onBlockedAction,
    this.blockedIconOnly = false,
    this.railBottom = 0,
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
    return ScannerViewport(
      controller: _controller,
      onDetect: _handleDetect,
      enabled: widget.enabled,
      disabledMessage: widget.disabledMessage,
      isProcessing: _isProcessing,
      onToggleTorch: _toggleTorch,
      fullBleed: widget.fullBleed,
      band: widget.band,
      onManualEntry: widget.onManualEntry,
      blockedActionLabel: widget.blockedActionLabel,
      onBlockedAction: widget.onBlockedAction,
      blockedIconOnly: widget.blockedIconOnly,
      railBottom: widget.railBottom,
    );
  }
}
