import 'evento.dart';

enum ScanStatus { reserved, notReserved, inactive, denied }

enum ScanType { solapine, tarjeta }

class EventoScan {
  final Evento evento;
  final DateTime timestamp;
  final String? puerta;

  /// Resultado de este intento concreto. El duplicado del mismo evento el mismo
  /// día queda `denied`, mientras que otros eventos del mismo día pueden pasar
  /// como `reserved`. Ya no se degrada el estado del registro entero.
  final ScanStatus status;

  const EventoScan({
    required this.evento,
    required this.timestamp,
    this.puerta,
    this.status = ScanStatus.reserved,
  });

  Map<String, dynamic> toJson() => {
    'evento': evento.name,
    'timestamp': timestamp.toIso8601String(),
    'puerta': puerta,
    'status': status.name,
  };

  factory EventoScan.fromJson(Map<String, dynamic> json) => EventoScan(
    evento: Evento.values.firstWhere((e) => e.name == json['evento']),
    timestamp: DateTime.parse(json['timestamp'] as String),
    puerta: json['puerta'] as String?,
    // Registros guardados antes de tener `status` por evento: se tratan como
    // reserved. Los denied viejos siguen representados por `ScanRecord.status`.
    status: ScanStatus.values.firstWhere(
      (s) => s.name == json['status'],
      orElse: () => ScanStatus.reserved,
    ),
  );
}

class ScanRecord {
  final String id;
  final String code;
  final ScanType type;
  final DateTime scannedAt;
  final String? personaId;
  final String? personaSolapine;
  final String? personaNombre;
  final int categoriaResidente;
  final List<EventoScan> eventos;
  final ScanStatus status;
  final bool isDuplicate;

  const ScanRecord({
    required this.id,
    required this.code,
    required this.type,
    required this.scannedAt,
    this.personaId,
    this.personaSolapine,
    this.personaNombre,
    this.categoriaResidente = 1,
    required this.eventos,
    required this.status,
    this.isDuplicate = false,
  });

  /// Timestamp del [EventoScan] más reciente (incluye intentos denegados).
  /// Ordena la lista —la actividad más reciente primero— y fecha la card.
  /// Fallback a [scannedAt] para registros sin eventos (datos viejos).
  DateTime get ultimoEscaneo {
    if (eventos.isEmpty) return scannedAt;
    return eventos
        .map((e) => e.timestamp)
        .reduce((a, b) => a.isAfter(b) ? a : b);
  }

  ScanRecord copyWith({
    String? id,
    String? code,
    ScanType? type,
    DateTime? scannedAt,
    String? personaId,
    String? personaSolapine,
    String? personaNombre,
    int? categoriaResidente,
    List<EventoScan>? eventos,
    ScanStatus? status,
    bool? isDuplicate,
  }) {
    return ScanRecord(
      id: id ?? this.id,
      code: code ?? this.code,
      type: type ?? this.type,
      scannedAt: scannedAt ?? this.scannedAt,
      personaId: personaId ?? this.personaId,
      personaSolapine: personaSolapine ?? this.personaSolapine,
      personaNombre: personaNombre ?? this.personaNombre,
      categoriaResidente: categoriaResidente ?? this.categoriaResidente,
      eventos: eventos ?? this.eventos,
      status: status ?? this.status,
      isDuplicate: isDuplicate ?? this.isDuplicate,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'type': type == ScanType.solapine ? 'solapine' : 'tarjeta',
    'scannedAt': scannedAt.toIso8601String(),
    'personaId': personaId,
    'personaSolapine': personaSolapine,
    'personaNombre': personaNombre,
    'categoriaResidente': categoriaResidente,
    'eventos': eventos.map((e) => e.toJson()).toList(),
    'status': status.name,
    'isDuplicate': isDuplicate,
  };

  factory ScanRecord.fromJson(Map<String, dynamic> json) => ScanRecord(
    id: json['id'] as String,
    code: json['code'] as String,
    type: (json['type'] as String) == 'solapine' ? ScanType.solapine : ScanType.tarjeta,
    scannedAt: DateTime.parse(json['scannedAt'] as String),
    personaId: json['personaId'] as String?,
    personaSolapine: json['personaSolapine'] as String?,
    personaNombre: json['personaNombre'] as String?,
    categoriaResidente: json['categoriaResidente'] as int? ?? 1,
    eventos: (json['eventos'] as List<dynamic>?)
        ?.map((e) => EventoScan.fromJson(e as Map<String, dynamic>))
        .toList() ?? [],
    // Un status desconocido (dato viejo/futuro o corrupto) no debe botar el
    // registro completo: se trata como reserved, igual que EventoScan.
    status: ScanStatus.values.firstWhere(
      (s) => s.name == json['status'],
      orElse: () => ScanStatus.reserved,
    ),
    isDuplicate: json['isDuplicate'] as bool? ?? false,
  );
}