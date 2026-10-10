import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../../data/services/storage_service.dart';
import '../../data/services/auto_delete_service.dart';
import '../../domain/entities/scan_record.dart';
import '../../domain/entities/evento.dart';
import '../../core/utils/validation_utils.dart';
import '../providers/persona_provider.dart';

/// Resultado de un intento de escaneo.
enum ScanOutcome {
  /// Quedó registrado: la persona está en el catálogo.
  registrado,

  /// Duplicado del mismo evento el mismo día: el intento queda `denied`.
  duplicado,

  /// Solapín fuera del catálogo: no se registra nada, solo se avisa.
  inactivo,

  /// Código con formato inválido: no se registra nada.
  invalido,
}

class ScanProvider extends ChangeNotifier {
  List<ScanRecord> _records = [];
  List<ScanRecord> _trashRecords = [];
  bool _isLoading = true;
  bool _initialized = false;

  Timer? _autoDeleteTimer;
  final StreamController<AutoDeleteNotification> _notifController =
      StreamController<AutoDeleteNotification>.broadcast();

  List<ScanRecord> get records => List.unmodifiable(_records);
  List<ScanRecord> get trashRecords => List.unmodifiable(_trashRecords);
  bool get isLoading => _isLoading;

  Stream<AutoDeleteNotification> get autoDeleteNotifications =>
      _notifController.stream;

  @override
  void dispose() {
    _autoDeleteTimer?.cancel();
    _notifController.close();
    super.dispose();
  }

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    _records = await StorageService.loadRecords();
    _trashRecords = await StorageService.loadTrash();
    _isLoading = false;
    _applyAutoDelete();
    _autoDeleteTimer =
        Timer.periodic(const Duration(hours: 1), (_) => _applyAutoDelete());
    notifyListeners();
  }

  void _applyAutoDelete() {
    final notif = AutoDeleteService.revisarScanRecords(_records, _trashRecords);
    if (notif.itemsMovidosAPapelera > 0 || notif.itemsEliminados > 0) {
      _records = notif.recordsRestantes;
      _trashRecords = notif.trashActualizada;
      _saveRecords();
      _saveTrash();
      _notifController.add(notif);
      notifyListeners();
    }
  }

  ScanOutcome processScan(String code, Evento evento, String? puerta, PersonaProvider personaProvider,
      {DateTime? timestamp}) {
    final codeNormalized = code.toUpperCase();
    if (!_isValidCode(codeNormalized)) return ScanOutcome.invalido;

    final persona = personaProvider.findPersona(codeNormalized);
    if (persona == null) {
      // Solapín fuera del catálogo (el sync baja solo activos): no se registra
      // nada ni se toca el historial; la UI solo avisa "Usuario Inactivo".
      return ScanOutcome.inactivo;
    }

    // [timestamp] es un hook de test para simular otro día; en producción es ahora.
    final now = timestamp ?? DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = todayStart.add(const Duration(days: 1));

    // CASO A: Verificar duplicado por código + evento + MISMA FECHA (día)
    final existingIndex = _records.indexWhere(
      (r) => r.code.toUpperCase() == codeNormalized &&
             r.eventos.any((e) => e.evento == evento &&
                 e.timestamp.isAfter(todayStart) && e.timestamp.isBefore(todayEnd))
    );

    if (existingIndex != -1) {
      final existing = _records[existingIndex];
      // El 2º intento del mismo evento el mismo día queda denegado y se registra
      // como un evento propio `denied`. Un escaneo legítimo de otro evento (o
      // día) recalcula `status` en el caso B y desmarca el registro completo.
      _records[existingIndex] = existing.copyWith(
        status: ScanStatus.denied,
        eventos: [...existing.eventos, EventoScan(
          evento: evento,
          timestamp: now,
          puerta: puerta,
          status: ScanStatus.denied,
        )],
      );
      _saveRecords();
      notifyListeners();
      return ScanOutcome.duplicado;
    }

    // Buscar si el código ya existe (para agregar evento a record existente)
    final sameCodeIndex = _records.indexWhere(
      (r) => r.code.toUpperCase() == codeNormalized
    );

    if (sameCodeIndex != -1) {
      final existing = _records[sameCodeIndex];
      _records[sameCodeIndex] = existing.copyWith(
        status: ScanStatus.reserved,
        eventos: [...existing.eventos, EventoScan(
          evento: evento,
          timestamp: now,
          puerta: puerta,
          status: ScanStatus.reserved,
        )],
      );
      _saveRecords();
      notifyListeners();
      return ScanOutcome.registrado;
    }

    // CASO C: Código nuevo. La persona existe: los desconocidos se cortaron
    // arriba, así que el registro siempre nace reserved.
    _records.add(ScanRecord(
      id: const Uuid().v4(),
      code: codeNormalized,
      type: ValidationUtils.detectType(codeNormalized),
      scannedAt: now,
      personaId: persona.idPersona,
      personaSolapine: persona.solapin,
      personaNombre: persona.nombreCompleto,
      categoriaResidente: persona.categoriaResidente,
      eventos: [EventoScan(evento: evento, timestamp: now, puerta: puerta, status: ScanStatus.reserved)],
      status: ScanStatus.reserved,
      isDuplicate: false,
    ));
    _saveRecords();
    notifyListeners();
    return ScanOutcome.registrado;
  }

  bool _isValidCode(String code) => ValidationUtils.isValidCode(code);

  void deleteRecord(ScanRecord record) {
    _records.removeWhere((r) => r.id == record.id);
    _trashRecords.add(record);
    _saveRecords();
    _saveTrash();
    notifyListeners();
  }

  void restoreRecord(ScanRecord record) {
    _trashRecords.removeWhere((r) => r.id == record.id);
    final existingIdx = _records.indexWhere((r) => r.id == record.id);
    if (existingIdx != -1) {
      _records[existingIdx] = record;
    } else {
      _records.add(record);
    }
    _saveRecords();
    _saveTrash();
    notifyListeners();
  }

  void clearTrash() {
    _trashRecords.clear();
    StorageService.clearTrash();
    notifyListeners();
  }

  void restoreAll() {
    for (final record in List.from(_trashRecords)) {
      _trashRecords.removeWhere((r) => r.id == record.id);
      final existingIdx = _records.indexWhere((r) => r.id == record.id);
      if (existingIdx != -1) {
        _records[existingIdx] = record;
      } else {
        _records.add(record);
      }
    }
    _saveRecords();
    _saveTrash();
    notifyListeners();
  }

  Future<void> _saveRecords() => StorageService.saveRecords(_records);
  Future<void> _saveTrash() => StorageService.saveTrash(_trashRecords);
}