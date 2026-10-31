import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/constants/app_constants.dart';

/// Tipo de resultado de un escaneo, para el banner sobre la cámara.
enum ScanFeedbackType { success, warning, error }

@immutable
class ScanFeedbackEvent {
  /// Identificador de la emisión: el banner lo usa como key para animar cada
  /// resultado nuevo aunque el texto se repita.
  final int id;
  final ScanFeedbackType tipo;
  final String titulo;
  final String? subtitulo;

  const ScanFeedbackEvent({
    required this.id,
    required this.tipo,
    required this.titulo,
    this.subtitulo,
  });
}

/// Estado efímero del último escaneo. El banner escucha acá; se oculta con la
/// misma duración que el resto de los avisos de la app (`avisoDuration`).
class ScanFeedbackProvider extends ChangeNotifier {
  ScanFeedbackEvent? _actual;
  ScanFeedbackEvent? get actual => _actual;

  Timer? _timer;
  int _secuencia = 0;

  void mostrar({
    required ScanFeedbackType tipo,
    required String titulo,
    String? subtitulo,
    Duration? duracion,
  }) {
    _timer?.cancel();
    _secuencia++;
    _actual = ScanFeedbackEvent(
      id: _secuencia,
      tipo: tipo,
      titulo: titulo,
      subtitulo: subtitulo,
    );
    notifyListeners();

    _timer = Timer(duracion ?? AppConstants.avisoDuration, _ocultar);
  }

  void _ocultar() {
    _actual = null;
    notifyListeners();
  }

  /// Cierre manual desde la X del banner: corta el timer y lo retira.
  void cerrar() {
    _timer?.cancel();
    _ocultar();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
