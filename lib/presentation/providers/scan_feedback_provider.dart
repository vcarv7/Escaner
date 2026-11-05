import 'package:flutter/foundation.dart';

import '../../domain/entities/scan_record.dart';

/// Tipo de resultado de un escaneo, para el badge del panel.
enum ScanFeedbackType { success, warning, error }

@immutable
class ScanFeedbackEvent {
  /// Identificador de la emisión: el panel lo usa como key para animar cada
  /// resultado nuevo aunque el texto se repita.
  final int id;
  final ScanFeedbackType tipo;
  final String titulo;
  final String? subtitulo;

  /// Registro del escaneo cuando existe (reservado o denegado). En un solapín
  /// inactivo no hay registro: solo el código.
  final ScanRecord? record;

  const ScanFeedbackEvent({
    required this.id,
    required this.tipo,
    required this.titulo,
    this.subtitulo,
    this.record,
  });
}

/// Último resultado del escaneo. Es persistente: el panel lo muestra hasta que
/// llegue otro escaneo (no hay timeout ni banner que desaparezca).
class ScanFeedbackProvider extends ChangeNotifier {
  ScanFeedbackEvent? _ultimo;
  ScanFeedbackEvent? get ultimo => _ultimo;

  int _secuencia = 0;

  void mostrar({
    required ScanFeedbackType tipo,
    required String titulo,
    String? subtitulo,
    ScanRecord? record,
  }) {
    _secuencia++;
    _ultimo = ScanFeedbackEvent(
      id: _secuencia,
      tipo: tipo,
      titulo: titulo,
      subtitulo: subtitulo,
      record: record,
    );
    notifyListeners();
  }

  void limpiar() {
    if (_ultimo == null) return;
    _ultimo = null;
    notifyListeners();
  }
}
