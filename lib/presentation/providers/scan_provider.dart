import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../../data/services/scan_record_store.dart';
import '../../data/services/auto_delete_service.dart';
import '../../data/services/excel_import_service.dart';
import '../../data/services/import_merge_service.dart';
import '../../domain/entities/scan_record.dart';
import '../../domain/entities/evento.dart';
import '../../domain/entities/persona.dart';
import '../../domain/entities/tarjeta.dart';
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

  /// Tarjeta fuera del catálogo de tarjetas: no se registra nada, solo se
  /// avisa. Se distingue de [inactivo] para que el operador no lea "Usuario
  /// Inactivo" cuando lo que no está activa es la tarjeta.
  tarjetaInactiva,

  /// Código con formato inválido: no se registra nada.
  invalido,
}

class ScanProvider extends ChangeNotifier {
  ScanProvider({ScanRecordStore? store})
      : _store = store ?? const SecureScanRecordStore();

  final ScanRecordStore _store;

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
    _records = await _store.load();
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
  ///
  /// [motivo] es el motivo del ingreso manual (ver `MotivoManual`). Solo tiene
  /// sentido con [manual]; se guarda por intento y no se propaga a los demás.
  ///
  /// [tarjeta] llega ya resuelta por el llamador: el catálogo de tarjetas vive
  /// en su propio provider y acá solo se decide qué se registra. Null para un
  /// solapín o para un código que no es de ninguna tarjeta del catálogo.
  ScanOutcome processScan(String code, Evento evento, String? puerta, PersonaProvider personaProvider,
      {DateTime? timestamp, bool permitirDesconocido = false, bool manual = false, String? motivo,
      TarjetaEscaneada? tarjeta}) {
    final codeNormalized = code.toUpperCase();
    if (!_isValidCode(codeNormalized)) return ScanOutcome.invalido;

    final canal = manual ? CanalIngreso.manual : CanalIngreso.escaneado;
    // El motivo pertenece SOLO al ingreso manual: un escaneo no lo tiene y
    // ningún registro viejo lo reconstruye.
    final motivoIntento = manual ? motivo : null;

    // Con tarjeta en el catálogo la identidad la da la tarjeta; si no, se busca
    // el solapín en el catálogo de personas.
    final persona = tarjeta == null ? personaProvider.findPersona(codeNormalized) : null;
    if (tarjeta == null && persona == null && !permitirDesconocido) {
      // Código fuera del catálogo (el sync baja solo activos): no se registra
      // nada ni se toca el historial. La UI solo avisa, y el aviso distingue
      // una tarjeta inactiva de un usuario inactivo.
      return ValidationUtils.esCodigoTarjeta(codeNormalized)
          ? ScanOutcome.tarjetaInactiva
          : ScanOutcome.inactivo;
    }

    final tipo = tarjeta != null
        ? ScanType.tarjeta
        : ValidationUtils.detectType(codeNormalized);
    // Credencial que se guarda y se muestra: el solapín PÚBLICO o, en una
    // tarjeta, su propio número. El código de barras del solapín es privado y
    // nunca sustituye al solapín.
    final credencial = _credencialVisible(
      persona: persona,
      codigo: codeNormalized,
      tipo: tipo,
      manual: manual,
    );
    final identidad = tarjeta != null
        ? _Identidad.deTarjeta(tarjeta)
        : _Identidad.dePersona(persona);

    // [timestamp] es un hook de test para simular otro día; en producción es ahora.
    final now = timestamp ?? DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    // Ojo: no usar `todayStart.add(const Duration(days: 1))`. En el cambio de
    // horario (DST) ese "día" dura 23 o 25 horas y el fin de día cae en el día
    // calendario equivocado. El constructor normaliza al inicio real del día
    // siguiente.
    final todayEnd = DateTime(now.year, now.month, now.day + 1);

    // CASO A: Verificar duplicado por persona + evento + MISMA FECHA (día)
    final existingIndex = _records.indexWhere(
      (r) => _esMismaPersona(
                 r,
                 idPersona: identidad.personaId,
                 solapinPersona: identidad.solapinPersona,
                 codigo: codeNormalized,
                 credencial: credencial,
               ) &&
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
          motivo: motivoIntento,
        )],
      );
      _saveRecords();
      notifyListeners();
      return ScanOutcome.duplicado;
    }

    // Buscar si la persona ya tiene registro (para agregar evento al existente)
    final sameCodeIndex = _records.indexWhere(
      (r) => _esMismaPersona(
        r,
        idPersona: identidad.personaId,
        solapinPersona: identidad.solapinPersona,
        codigo: codeNormalized,
        credencial: credencial,
      )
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
          motivo: motivoIntento,
        )],
      );
      _saveRecords();
      notifyListeners();
      return ScanOutcome.registrado;
    }

    // CASO C: Persona nueva. La credencial que se guarda es el solapín
    // público (o el número de la tarjeta); el código escaneado se queda solo en
    // `code`, que sirve para resolver y deduplicar (nunca se muestra).
    _records.add(ScanRecord(
      id: const Uuid().v4(),
      code: codeNormalized,
      type: tipo,
      scannedAt: now,
      personaId: identidad.personaId,
      personaSolapine: credencial,
      personaNombre: identidad.nombre,
      personaArea: identidad.area,
      personaCi: identidad.ci,
      categoriaResidente: identidad.categoriaResidente,
      tarjetaId: identidad.tarjetaId,
      tarjetaEstado: identidad.tarjetaEstado,
      tarjetaTipo: identidad.tarjetaTipo,
      tarjetaVence: identidad.tarjetaVence,
      eventos: [EventoScan(
        evento: evento,
        timestamp: now,
        puerta: puerta,
        status: ScanStatus.reserved,
        canal: canal,
        motivo: motivoIntento,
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

  /// Credencial que se guarda en el registro: el solapín PÚBLICO.
  ///
  /// - Persona en el catálogo: su solapín (`solapin`). El código de barras
  ///   (`codigoSolapin`) es privado y no se guarda como credencial.
  /// - Tarjeta: su propio número, que va impreso en la tarjeta.
  /// - Ingreso manual sin persona: lo que escribió el operador; el diálogo
  ///   pide "el número de solapín", así que es público.
  /// - Escaneo sin persona en el catálogo: nada. Sin solapín no hay
  ///   credencial, y el código de barras no la sustituye.
  String? _credencialVisible({
    required Persona? persona,
    required String codigo,
    required ScanType tipo,
    required bool manual,
  }) {
    if (tipo == ScanType.tarjeta) return codigo;
    if (persona != null) {
      final solapin = persona.solapin.trim();
      return solapin.isEmpty ? null : solapin;
    }
    return manual ? codigo : null;
  }

  /// true si el registro [r] es del mismo sujeto que el escaneo actual.
  ///
  /// Compara por persona y no solo por el código escaneado: un registro
  /// importado guarda el solapín público como `code` y un escaneo guarda el
  /// código de barras, así que comparar solo `code` abría una tarjeta
  /// duplicada para la misma persona. Con la tarjeta pasa lo mismo: la misma
  /// persona puede pasar con solapín o con tarjeta, y es una sola comida.
  bool _esMismaPersona(
    ScanRecord r, {
    required String? idPersona,
    required String? solapinPersona,
    required String codigo,
    String? credencial,
  }) {
    if (idPersona != null) {
      if (r.personaId != null) return r.personaId == idPersona;
      // Registro viejo sin id: lo identifican el solapín público y el código.
      return _mismoTexto(r.personaSolapine, solapinPersona) ||
          _mismoTexto(r.code, codigo);
    }
    // Sin persona en el catálogo (ingreso manual): el código escrito.
    return _mismoTexto(r.code, codigo) ||
        _mismoTexto(r.personaSolapine, credencial);
  }

  /// Compara dos credenciales sin distinguir mayúsculas. Vacío o nulo no
  /// coincide con nada: dos registros sin solapín no son la misma persona.
  bool _mismoTexto(String? a, String? b) {
    final x = a?.trim().toUpperCase();
    final y = b?.trim().toUpperCase();
    if (x == null || x.isEmpty || y == null || y.isEmpty) return false;
    return x == y;
  }

  /// Cola de escritura: encadena los guardados para que dos escaneos seguidos
  /// no compitan por el mismo JSON (antes ganaba la última en terminar, no la
  /// última lógica, y podía persistirse un estado viejo).
  Future<void> _saveChain = Future<void>.value();

  void _encolarSave(Future<void> Function() escribir) {
    _saveChain = _saveChain.then((_) => escribir()).catchError((_) {});
  }

  void _saveRecords() {
    _encolarSave(() async {
      await _store.save(_records);
    });
  }
}

/// Quién es el sujeto del escaneo y qué se guarda como snapshot.
///
/// Separa el armado de la identidad del flujo de dedup para que `processScan`
/// no tenga que saber si vino por solapín o por tarjeta.
class _Identidad {
  /// Clave de deduplicación contra el resto del historial.
  final String? personaId;

  /// Solapín público de la persona, para reconocer registros viejos sin id.
  final String? solapinPersona;

  final String? nombre;
  final String? area;
  final String? ci;
  final int? categoriaResidente;
  final String? tarjetaId;
  final String? tarjetaEstado;
  final String? tarjetaTipo;
  final DateTime? tarjetaVence;

  const _Identidad({
    this.personaId,
    this.solapinPersona,
    this.nombre,
    this.area,
    this.ci,
    this.categoriaResidente,
    this.tarjetaId,
    this.tarjetaEstado,
    this.tarjetaTipo,
    this.tarjetaVence,
  });

  /// Identidad de un solapín (o de un ingreso manual sin catálogo).
  factory _Identidad.dePersona(Persona? persona) {
    if (persona == null) return const _Identidad();
    return _Identidad(
      personaId: persona.idPersona,
      solapinPersona: persona.solapin,
      nombre: persona.nombreCompleto,
      area: persona.area,
      ci: persona.ci,
      categoriaResidente: persona.categoriaResidente,
    );
  }

  /// Identidad de una tarjeta.
  ///
  /// El nombre y la CI salen de la propia tarjeta: vienen siempre, incluso
  /// cuando su dueño no está en el catálogo de personas. Cuando la persona sí
  /// se resolvió, se completa con lo que solo el catálogo sabe (categoría de
  /// residencia y el nombre del área).
  factory _Identidad.deTarjeta(TarjetaEscaneada escaneada) {
    final tarjeta = escaneada.tarjeta;
    final persona = escaneada.persona;
    final nombreTarjeta = tarjeta.personaAsignadaNombre.trim();
    final ciTarjeta = tarjeta.personaAsignadaCi?.trim();
    final areaTarjeta = tarjeta.personaAsignadaEstructura?.trim();

    return _Identidad(
      // El id del catálogo manda cuando se pudo resolver: es la misma clave
      // que usa el registro del solapín de esa persona. Si no, se usa el id
      // que trae la tarjeta (en las de tipo `persona` ES el del catálogo; en
      // las de `torpedo` vive en otra tabla, pero igual sirve para agrupar sus
      // propios accesos).
      personaId: _personaIdDe(tarjeta, persona),
      solapinPersona: persona?.solapin,
      nombre: nombreTarjeta.isNotEmpty
          ? nombreTarjeta
          : persona?.nombreCompleto,
      area: (persona?.area.isNotEmpty ?? false) ? persona!.area : areaTarjeta,
      ci: persona?.ci ?? ciTarjeta,
      categoriaResidente: persona?.categoriaResidente,
      tarjetaId: tarjeta.id.toString(),
      tarjetaEstado: tarjeta.estadoNombre,
      tarjetaTipo: tarjeta.tipoNombre,
      tarjetaVence: tarjeta.fechaFinConfiguracion,
    );
  }

  static String? _personaIdDe(Tarjeta tarjeta, Persona? persona) {
    final idPersona = persona?.idPersona.trim() ?? '';
    if (idPersona.isNotEmpty) return idPersona;
    final idTarjeta = tarjeta.personaAsignadaId.trim();
    return idTarjeta.isEmpty ? null : idTarjeta;
  }
}
