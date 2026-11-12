import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../../data/services/storage_service.dart';
import '../../data/services/auto_delete_service.dart';
import '../../data/services/excel_import_service.dart';
import '../../data/services/import_merge_service.dart';
import '../../domain/entities/scan_record.dart';
import '../../domain/entities/evento.dart';
import '../../domain/entities/persona.dart';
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
  bool _isLoading = true;
  bool _initialized = false;

  Timer? _autoDeleteTimer;
  final StreamController<AutoDeleteNotification> _notifController =
      StreamController<AutoDeleteNotification>.broadcast();

  List<ScanRecord> get records => List.unmodifiable(_records);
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
    _isLoading = false;
    _applyAutoDelete();
    _autoDeleteTimer =
        Timer.periodic(const Duration(hours: 1), (_) => _applyAutoDelete());
    notifyListeners();
  }

  void _applyAutoDelete() {
    final notif = AutoDeleteService.revisarScanRecords(_records);
    if (notif.itemsEliminados > 0 || notif.eventosPodados > 0) {
      _records = notif.recordsRestantes;
      _saveRecords();
      _notifController.add(notif);
      notifyListeners();
    }
  }

  /// [permitirDesconocido] lo usa el ingreso manual: un código fuera del
  /// catálogo se registra igual (nace con solo el solapín); por cámara queda
  /// el aviso "Usuario Inactivo" sin registrar nada.
  ///
  /// [manual] marca el intento como "torpedo" (ingreso por el FAB). No cambia
  /// la validación ni el duplicado: un manual del mismo evento y día sigue
  /// denegado, pero queda registrado con su canal para Reporte.
  ScanOutcome processScan(String code, Evento evento, String? puerta, PersonaProvider personaProvider,
      {DateTime? timestamp, bool permitirDesconocido = false, bool manual = false}) {
    final codeNormalized = code.toUpperCase();
    if (!_isValidCode(codeNormalized)) return ScanOutcome.invalido;

    final canal = manual ? CanalIngreso.manual : CanalIngreso.escaneado;

    final persona = personaProvider.findPersona(codeNormalized);
    if (persona == null && !permitirDesconocido) {
      // Solapín fuera del catálogo (el sync baja solo activos): no se registra
      // nada ni se toca el historial; la UI solo avisa "Usuario Inactivo".
      return ScanOutcome.inactivo;
    }

    // [timestamp] es un hook de test para simular otro día; en producción es ahora.
    final now = timestamp ?? DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    // Ojo: no usar `todayStart.add(const Duration(days: 1))`. En el cambio de
    // horario (DST) ese "día" dura 23 o 25 horas y el fin de día cae en el día
    // calendario equivocado. El constructor normaliza al inicio real del día
    // siguiente.
    final todayEnd = DateTime(now.year, now.month, now.day + 1);

    // CASO A: Verificar duplicado por código + evento + MISMA FECHA (día)
    final existingIndex = _records.indexWhere(
      (r) => r.code.toUpperCase() == codeNormalized &&
             r.eventos.any((e) => e.evento == evento &&
                 // Barrera inicial cerrada: un escaneo a las 00:00:00.000
                 // exactas también cuenta para el dedup del día.
                 !e.timestamp.isBefore(todayStart) &&
                 e.timestamp.isBefore(todayEnd))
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
          canal: canal,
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
          canal: canal,
        )],
      );
      _saveRecords();
      notifyListeners();
      return ScanOutcome.registrado;
    }

    // CASO C: Código nuevo. La persona puede faltar si vino del ingreso manual
    // (`permitirDesconocido`): en ese caso el solapín es la única información.
    _records.add(ScanRecord(
      id: const Uuid().v4(),
      code: codeNormalized,
      type: ValidationUtils.detectType(codeNormalized),
      scannedAt: now,
      personaId: persona?.idPersona,
      personaSolapine: persona?.solapin ?? codeNormalized,
      personaNombre: persona?.nombreCompleto,
      personaArea: persona?.area,
      personaCi: persona?.ci,
      categoriaResidente: persona?.categoriaResidente ?? 1,
      eventos: [EventoScan(
        evento: evento,
        timestamp: now,
        puerta: puerta,
        status: ScanStatus.reserved,
        canal: canal,
      )],
      status: ScanStatus.reserved,
    ));
    _saveRecords();
    notifyListeners();
    return ScanOutcome.registrado;
  }

  /// Unifica una lista de accesos importada (Excel de otro operador) con los
  /// escaneos locales. Devuelve el resumen para la UI y persiste si hubo
  /// cambios.
  ImportResumen applyImport(
    List<FilaImportada> filas,
    Persona? Function(String codigo) resolverPersona,
  ) {
    final resultado =
        ImportMergeService.merge(_records, filas, resolverPersona);
    _records = resultado.records;
    if (resultado.resumen.huboCambios) {
      _saveRecords();
    }
    notifyListeners();
    return resultado.resumen;
  }

  /// Pases válidos LOCALES del (evento, día): lo que consume el plan de
  /// comidas. Un pase por persona: el duplicado denegado no suma y los
  /// importados tampoco —cada puerta desquita su plan con sus escaneos.
  int pasesValidosLocales(Evento evento, DateTime dia) {
    return _records
        .where((record) => record.eventos.any((e) =>
            e.evento == evento &&
            e.status == ScanStatus.reserved &&
            e.origen == OrigenScan.local &&
            e.timestamp.year == dia.year &&
            e.timestamp.month == dia.month &&
            e.timestamp.day == dia.day))
        .length;
  }

  bool _isValidCode(String code) => ValidationUtils.isValidCode(code);

  /// Cola de escritura: encadena los guardados para que dos escaneos seguidos
  /// no compitan por el mismo JSON (antes ganaba la última en terminar, no la
  /// última lógica, y podía persistirse un estado viejo).
  Future<void> _saveChain = Future<void>.value();

  void _encolarSave(Future<void> Function() escribir) {
    _saveChain = _saveChain.then((_) => escribir()).catchError((_) {});
  }

  void _saveRecords() {
    _encolarSave(() async {
      await StorageService.saveRecords(_records);
    });
  }
}