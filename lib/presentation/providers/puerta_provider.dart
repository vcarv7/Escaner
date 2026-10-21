import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../data/services/scan_selection_storage_service.dart';
import '../../domain/entities/puerta.dart';

/// Puerta activa del operador.
///
/// La selección se guarda para mantenerla al reabrir la app; al restaurarla se
/// valida contra el catálogo para no entregarle al selector una puerta que ya
/// no existe.
class PuertaProvider extends ChangeNotifier {
  String? _puertaSeleccionada;

  String? get puertaSeleccionada => _puertaSeleccionada;
  bool get tienePuertaSeleccionada => _puertaSeleccionada != null;

  /// Restaura la puerta guardada solo si existe en [PuertaService.puertas].
  ///
  /// Los errores de storage se capturan: la app arranca sin puerta y la pide
  /// en el primer escaneo, como antes.
  Future<void> init() async {
    try {
      final guardada = await ScanSelectionStorageService.loadPuerta();
      if (guardada == null) return;
      if (!PuertaService.puertas.any((p) => p.numero == guardada)) {
        debugPrint(
          'PuertaProvider: la puerta guardada "$guardada" no existe en el '
          'catálogo; se ignora.',
        );
        return;
      }
      _aplicar(guardada);
    } catch (error) {
      debugPrint('PuertaProvider: no se pudo restaurar la puerta: $error');
    }
  }

  void seleccionarPuerta(String puerta) {
    _puertaSeleccionada = puerta;
    notifyListeners();
    unawaited(_guardarPuerta(puerta));
  }

  void limpiarPuerta() {
    _puertaSeleccionada = null;
    notifyListeners();
    unawaited(_borrarPuerta());
  }

  void _aplicar(String puerta) {
    if (_puertaSeleccionada == puerta) return;
    _puertaSeleccionada = puerta;
    notifyListeners();
  }

  Future<void> _guardarPuerta(String puerta) async {
    try {
      await ScanSelectionStorageService.savePuerta(puerta);
    } catch (error) {
      debugPrint('PuertaProvider: no se pudo guardar la puerta: $error');
    }
  }

  Future<void> _borrarPuerta() async {
    try {
      await ScanSelectionStorageService.clearPuerta();
    } catch (error) {
      debugPrint(
        'PuertaProvider: no se pudo borrar la puerta guardada: $error',
      );
    }
  }
}
