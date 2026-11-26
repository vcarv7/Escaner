import 'evento.dart';

enum ScanStatus { reserved, notReserved, inactive, denied }

enum ScanType { solapine, tarjeta }

/// Tipos de acceso denegado que puede acumular una persona en una tupla
/// (evento, día).
enum TipoDenegado {
  /// La misma puerta 2+ veces: volvió a pasar por donde ya había pasado.
  multiple,

  /// 2+ puertas distintas: cada puerta lo registró "bien" y el cruce aparece
  /// al unificar las listas (import).
  cruzado,
}

/// De dónde salió el intento: escaneado en este teléfono o llegado en una
/// lista importada. El plan de comidas solo descuenta los locales.
enum OrigenScan { local, importado }

/// Cómo entró el intento: por la cámara del teléfono o escrito a mano desde el
/// FAB. Es por intento y no por registro: la misma persona puede pasar por
/// cámara a un evento y ser ingresada a mano en otro.
///
/// `manual` es el "torpedo" del comedor: se muestra con esa palabra en la UI.
enum CanalIngreso {
  escaneado('Escaneado'),
  manual('Torpedo');

  /// Etiqueta visible en la tarjeta y en el filtro de Reporte.
  final String displayName;

  const CanalIngreso(this.displayName);
}

class EventoScan {
  final Evento evento;
  final DateTime timestamp;
  final String? puerta;

  /// Resultado de este intento concreto. El duplicado del mismo evento el mismo
  /// día queda `denied`, mientras que otros eventos del mismo día pueden pasar
  /// como `reserved`. Ya no se degrada el estado del registro entero.
  final ScanStatus status;

  /// Origen del intento. Los registros viejos (sin el campo) se leen como
  /// locales.
  final OrigenScan origen;

  /// Cómo entró el intento (cámara o ingreso manual). Los registros viejos
  /// (sin el campo) se leen como escaneados: no hay forma de reconstruirlo.
  final CanalIngreso canal;

  /// Motivo del ingreso manual (el "torpedo" del comedor): qué pasó con esa
  /// persona que no pudo pasar por el flujo normal.
  ///
  /// Es por INTENTO y no por registro: la misma persona puede entrar a mano un
  /// evento y por cámara otro, y el motivo solo aplica al manual. Los escaneos
  /// y los registros viejos lo dejan vacío.
  final String? motivo;

  const EventoScan({
    required this.evento,
    required this.timestamp,
    this.puerta,
    this.status = ScanStatus.reserved,
    this.origen = OrigenScan.local,
    this.canal = CanalIngreso.escaneado,
    this.motivo,
  });

  Map<String, dynamic> toJson() => {
    'evento': evento.name,
    // UTC: en el cambio de horario la hora local se repite y el ISO sin zona
    // es ambiguo (dos instantes distintos con el mismo texto).
    'timestamp': timestamp.toUtc().toIso8601String(),
    'puerta': puerta,
    'status': status.name,
    'origen': origen.name,
    'canal': canal.name,
    'motivo': motivo,
  };

  factory EventoScan.fromJson(Map<String, dynamic> json) => EventoScan(
    evento: Evento.values.firstWhere((e) => e.name == json['evento']),
    timestamp: DateTime.parse(json['timestamp'] as String).toLocal(),
    puerta: json['puerta'] as String?,
    // Registros guardados antes de tener `status` por evento: se tratan como
    // reserved. Los denied viejos siguen representados por `ScanRecord.status`.
    status: ScanStatus.values.firstWhere(
      (s) => s.name == json['status'],
      orElse: () => ScanStatus.reserved,
    ),
    // Registros guardados antes de tener `origen`: eran escaneos locales.
    origen: OrigenScan.values.firstWhere(
      (o) => o.name == json['origen'],
      orElse: () => OrigenScan.local,
    ),
    // Registros guardados antes de tener `canal`: entraron por cámara.
    canal: CanalIngreso.values.firstWhere(
      (c) => c.name == json['canal'],
      orElse: () => CanalIngreso.escaneado,
    ),
    motivo: json['motivo'] as String?,
  );
}

/// Evento con intentos denegados en un día: [veces] es la cantidad de intentos
/// denegados de ese evento ese día (el primer pase válido que abrió el bloqueo
/// no suma) y [ultimo] el último intento registrado (para puerta/hora).
typedef IntentoDenegado = ({Evento evento, int veces, EventoScan ultimo});

class ScanRecord {
  final String id;
  final String code;
  final ScanType type;
  final DateTime scannedAt;
  final String? personaId;
  final String? personaSolapine;
  final String? personaNombre;

  /// Área/organización de la persona al momento del escaneo (snapshot, igual
  /// que nombre y solapín): la usa el export de la lista de accesos.
  final String? personaArea;

  /// CI de la persona al momento del escaneo (snapshot, igual que el nombre):
  /// de sus primeros 6 dígitos sale la edad que muestra la card del Cajero.
  final String? personaCi;

  /// Residencia de la persona al momento del escaneo: 1 = interno, 2 = externo.
  ///
  /// `null` = no se sabía. No se rellena con 1: el backend cuenta la residencia
  /// desconocida como externa, y un `?? 1` marcaba interno a quien no lo traía.
  final int? categoriaResidente;

  /// Datos de la TARJETA de alimentación, cuando el registro entró por una.
  ///
  /// Son un snapshot, igual que el nombre y el solapín: si después se cambia
  /// el estado de la tarjeta en el servidor, el registro sigue diciendo con qué
  /// estado pasó esa persona. En un solapín quedan todos en `null`.
  final String? tarjetaId;
  final String? tarjetaEstado;
  final String? tarjetaTipo;

  /// Hasta cuándo estaba configurada la tarjeta al momento del escaneo.
  ///
  /// Solo se muestra: hoy hay tarjetas con esta fecha vencida que el servidor
  /// sigue sirviendo como activas, así que usarla para denegar el pase dejaría
  /// fuera a casi todo el mundo.
  final DateTime? tarjetaVence;

  final List<EventoScan> eventos;
  final ScanStatus status;

  const ScanRecord({
    required this.id,
    required this.code,
    required this.type,
    required this.scannedAt,
    this.personaId,
    this.personaSolapine,
    this.personaNombre,
    this.personaArea,
    this.personaCi,
    this.categoriaResidente,
    this.tarjetaId,
    this.tarjetaEstado,
    this.tarjetaTipo,
    this.tarjetaVence,
    required this.eventos,
    required this.status,
  });

  /// true si se registró con una tarjeta de alimentación.
  bool get esTarjeta => type == ScanType.tarjeta;

  /// true si el registro trae los datos de la tarjeta (o sea, entró por una
  /// tarjeta que sí estaba en el catálogo). Un ingreso manual con un código de
  /// tarjeta desconocida no los trae.
  bool get tieneDatosTarjeta =>
      tarjetaEstado != null || tarjetaTipo != null || tarjetaVence != null;

  /// Timestamp del [EventoScan] más reciente (incluye intentos denegados).
  /// Ordena la lista —la actividad más reciente primero— y fecha la card.
  /// Fallback a [scannedAt] para registros sin eventos (datos viejos).
  DateTime get ultimoEscaneo {
    if (eventos.isEmpty) return scannedAt;
    return eventos
        .map((e) => e.timestamp)
        .reduce((a, b) => a.isAfter(b) ? a : b);
  }

  /// true si el registro no tiene datos de persona: ingreso manual de un
  /// código fuera del catálogo. La tarjeta y el export muestran solo el
  /// solapín.
  bool get sinPersona => personaId == null && personaNombre == null;

  /// Credencial VISIBLE del registro: el número público del solapín.
  ///
  /// [code] es el código escaneado, o sea el código de barras privado
  /// (`codigoSolapin` del catálogo): no se muestra, no se anuncia y no se
  /// exporta. Lo que el operador ve es [personaSolapine], que es el solapín
  /// impreso (`solapin`).
  ///
  /// La tarjeta es la excepción: su número es el propio de la tarjeta y va
  /// impreso en ella, así que se conserva [code]. Un solapín sin credencial
  /// visible no tiene nada que mostrar (null): el código de barras no
  /// sustituye al solapín.
  String? get credencialVisible {
    if (type == ScanType.tarjeta) return code;
    final solapin = personaSolapine?.trim();
    if (solapin == null || solapin.isEmpty) return null;
    return solapin;
  }

  /// Identidad de la persona para agrupar accesos: el id del catálogo cuando
  /// existe, si no el solapín público y, como último recurso, el código
  /// escaneado (que nunca se muestra ni se exporta).
  String get clavePersona {
    final id = personaId?.trim();
    if (id != null && id.isNotEmpty) return 'id:$id';

    final credencial = credencialVisible?.trim().toUpperCase();
    if (credencial != null && credencial.isNotEmpty) return 'cred:$credencial';

    return 'code:${code.trim().toUpperCase()}';
  }

  /// Cantidad de intentos del mismo evento en el mismo día calendario que
  /// [intento]: "cuántas veces pasó".
  int vecesEnDiaDe(EventoScan intento) {
    return eventos
        .where((e) =>
            e.evento == intento.evento &&
            e.timestamp.year == intento.timestamp.year &&
            e.timestamp.month == intento.timestamp.month &&
            e.timestamp.day == intento.timestamp.day)
        .length;
  }

  /// Cantidad de intentos DENEGADOS del mismo evento en el mismo día que
  /// [intento]: es el número que muestra la tarjeta ("Acceso múltiple x2").
  /// A diferencia de [vecesEnDiaDe], el primer pase válido no suma.
  int denegadosEnDiaDe(EventoScan intento) {
    return eventos
        .where((e) =>
            e.evento == intento.evento &&
            e.status == ScanStatus.denied &&
            e.timestamp.year == intento.timestamp.year &&
            e.timestamp.month == intento.timestamp.month &&
            e.timestamp.day == intento.timestamp.day)
        .length;
  }

  /// true si el registro tiene algún intento de [evento] en el día de [dia].
  /// Lo usa el contador del feed: solapines de HOY del evento actual.
  bool tieneEventoEnDia(Evento evento, DateTime dia) {
    return eventos.any((e) =>
        e.evento == evento &&
        e.timestamp.year == dia.year &&
        e.timestamp.month == dia.month &&
        e.timestamp.day == dia.day);
  }

  /// true si el registro tuvo actividad (su [ultimoEscaneo], o [scannedAt] si
  /// no tiene eventos) en el día de [dia]. El feed del escáner muestra solo
  /// los escaneos de HOY: al cambiar el día arranca vacío y los anteriores
  /// quedan en Reporte.
  bool tieneActividadEnDia(DateTime dia) {
    final ultimo = ultimoEscaneo;
    return ultimo.year == dia.year &&
        ultimo.month == dia.month &&
        ultimo.day == dia.day;
  }

  /// Último intento cuyo evento esté en [filtro]. Con [filtro] vacío devuelve
  /// el último intento del registro; sin coincidencias, null.
  EventoScan? ultimoIntentoPara(List<Evento> filtro) {
    if (eventos.isEmpty) return null;
    if (filtro.isEmpty) return eventos.last;
    for (final intento in eventos.reversed) {
      if (filtro.contains(intento.evento)) return intento;
    }
    return null;
  }

  /// Eventos del día de [referencia] cuyo último intento del día quedó
  /// denegado, agrupados por evento y en orden cronológico de aparición.
  /// [IntentoDenegado.veces] cuenta SOLO los intentos denegados: en el primer
  /// denegado vale 1, no 2.
  /// Con [filtro] no vacío solo se consideran esos eventos.
  List<IntentoDenegado> denegadosDelDia(
    EventoScan referencia, {
    List<Evento> filtro = const [],
  }) {
    bool enAlcance(Evento evento) => filtro.isEmpty || filtro.contains(evento);

    final delDia = eventos.where((e) =>
        enAlcance(e.evento) &&
        e.timestamp.year == referencia.timestamp.year &&
        e.timestamp.month == referencia.timestamp.month &&
        e.timestamp.day == referencia.timestamp.day);

    final resultado = <IntentoDenegado>[];
    final procesados = <Evento>{};
    for (final intento in delDia) {
      if (!procesados.add(intento.evento)) continue;
      final delEvento =
          delDia.where((e) => e.evento == intento.evento).toList();
      if (delEvento.last.status == ScanStatus.denied) {
        resultado.add((
          evento: intento.evento,
          veces: delEvento.where((e) => e.status == ScanStatus.denied).length,
          ultimo: delEvento.last,
        ));
      }
    }
    return resultado;
  }

  /// Tipos de denegado de la tupla (evento, día) de [referencia]:
  /// - `multiple`: alguna puerta se repite (2+ intentos en la misma puerta);
  /// - `cruzado`: 2+ puertas distintas (con número conocido).
  ///
  /// Vacío con un solo intento o sin datos de puerta suficientes: un intento
  /// suelto sin puerta no se clasifica para no inventar un cruce.
  Set<TipoDenegado> tiposDenegadoEnDia(EventoScan referencia) {
    final delDia = eventos
        .where((e) =>
            e.evento == referencia.evento &&
            e.timestamp.year == referencia.timestamp.year &&
            e.timestamp.month == referencia.timestamp.month &&
            e.timestamp.day == referencia.timestamp.day)
        .toList();
    if (delDia.length < 2) return const {};

    final porPuerta = <String, int>{};
    for (final e in delDia) {
      final puerta = e.puerta ?? '';
      porPuerta[puerta] = (porPuerta[puerta] ?? 0) + 1;
    }

    final tipos = <TipoDenegado>{};
    if (porPuerta.values.any((veces) => veces > 1)) {
      tipos.add(TipoDenegado.multiple);
    }
    if (porPuerta.keys.where((p) => p.isNotEmpty).length > 1) {
      tipos.add(TipoDenegado.cruzado);
    }
    return tipos;
  }

  ScanRecord copyWith({
    String? id,
    String? code,
    ScanType? type,
    DateTime? scannedAt,
    String? personaId,
    String? personaSolapine,
    String? personaNombre,
    String? personaArea,
    String? personaCi,
    int? categoriaResidente,
    String? tarjetaId,
    String? tarjetaEstado,
    String? tarjetaTipo,
    DateTime? tarjetaVence,
    List<EventoScan>? eventos,
    ScanStatus? status,
  }) {
    return ScanRecord(
      id: id ?? this.id,
      code: code ?? this.code,
      type: type ?? this.type,
      scannedAt: scannedAt ?? this.scannedAt,
      personaId: personaId ?? this.personaId,
      personaSolapine: personaSolapine ?? this.personaSolapine,
      personaNombre: personaNombre ?? this.personaNombre,
      personaArea: personaArea ?? this.personaArea,
      personaCi: personaCi ?? this.personaCi,
      categoriaResidente: categoriaResidente ?? this.categoriaResidente,
      tarjetaId: tarjetaId ?? this.tarjetaId,
      tarjetaEstado: tarjetaEstado ?? this.tarjetaEstado,
      tarjetaTipo: tarjetaTipo ?? this.tarjetaTipo,
      tarjetaVence: tarjetaVence ?? this.tarjetaVence,
      eventos: eventos ?? this.eventos,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'type': type == ScanType.solapine ? 'solapine' : 'tarjeta',
    'scannedAt': scannedAt.toUtc().toIso8601String(),
    'personaId': personaId,
    'personaSolapine': personaSolapine,
    'personaNombre': personaNombre,
    'personaArea': personaArea,
    'personaCi': personaCi,
    'categoriaResidente': categoriaResidente,
    // Solo en los registros con tarjeta; en los viejos la clave ni aparece y
    // el lector los trata como null.
    if (tarjetaId != null) 'tarjetaId': tarjetaId,
    if (tarjetaEstado != null) 'tarjetaEstado': tarjetaEstado,
    if (tarjetaTipo != null) 'tarjetaTipo': tarjetaTipo,
    if (tarjetaVence != null) 'tarjetaVence': tarjetaVence!.toIso8601String(),
    'eventos': eventos.map((e) => e.toJson()).toList(),
    'status': status.name,
  };

  factory ScanRecord.fromJson(Map<String, dynamic> json) => ScanRecord(
    id: json['id'] as String,
    code: json['code'] as String,
    type: (json['type'] as String) == 'solapine' ? ScanType.solapine : ScanType.tarjeta,
    scannedAt: DateTime.parse(json['scannedAt'] as String).toLocal(),
    personaId: json['personaId'] as String?,
    personaSolapine: json['personaSolapine'] as String?,
    personaNombre: json['personaNombre'] as String?,
    personaArea: json['personaArea'] as String?,
    personaCi: json['personaCi'] as String?,
    categoriaResidente: json['categoriaResidente'] as int?,
    tarjetaId: json['tarjetaId'] as String?,
    tarjetaEstado: json['tarjetaEstado'] as String?,
    tarjetaTipo: json['tarjetaTipo'] as String?,
    tarjetaVence: json['tarjetaVence'] == null
        ? null
        : DateTime.tryParse(json['tarjetaVence'] as String)?.toLocal(),
    eventos: (json['eventos'] as List<dynamic>?)
        ?.map((e) => EventoScan.fromJson(e as Map<String, dynamic>))
        .toList() ?? [],
    // Un status desconocido (dato viejo/futuro o corrupto) no debe botar el
    // registro completo: se trata como reserved, igual que EventoScan.
    status: ScanStatus.values.firstWhere(
      (s) => s.name == json['status'],
      orElse: () => ScanStatus.reserved,
    ),
  );
}