import 'persona.dart';

/// Tarjeta de alimentación del comedor.
///
/// Es una credencial DISTINTA del solapín. El operador la escanea igual (el
/// código de barras trae [codigo]), pero lo que se muestra no es la persona del
/// catálogo sino la tarjeta: su estado, su tipo y hasta cuándo está configurada.
///
/// El catálogo llega de `/api/v1/cajero/tarjeta-alimentacion/`, un endpoint
/// aparte del de personas. En el servidor de preview los códigos son `TA` + 9
/// alfanuméricos (11 caracteres) y ningún solapín —ni público ni
/// `codigoSolapin`— empieza por `TA`, así que el prefijo desempata cuando el
/// código escaneado no está en ningún catálogo.
class Tarjeta {
  /// Id de la tarjeta en el servidor.
  final int id;

  /// Código de barras de la tarjeta: es lo que se escanea y la clave del
  /// índice local.
  final String codigo;

  /// Número de serie impreso (`000001`). No se escanea: solo identifica la
  /// tarjeta físicamente y no se repite entre tarjetas.
  final String numeroSerie;

  /// Estado de la tarjeta según el nomenclador (`Con Acceso` / `Sin Acceso`).
  ///
  /// Solo se muestra: es el operador quien decide con el estado delante, y el
  /// sync baja únicamente las activas, que hoy son todas "Con Acceso".
  final String estadoNombre;

  /// Tipo de tarjeta (`Nuevo Ingreso`, `Familiar`, `Tramites UCI`...).
  final String tipoNombre;

  final bool activo;

  /// Asignación de la tarjeta a una persona (id de la tabla de asignaciones).
  final int? asignacionId;

  /// Id de la persona asignada, normalizado a texto porque el API lo entrega
  /// de dos formas: hash (`0fa9dce4...`) cuando [personaAsignadaTipo] es
  /// `persona` y entero (`595`) cuando es `torpedo`.
  ///
  /// Con `persona` el id ES el `idPersona` del catálogo de personas; con
  /// `torpedo` NO lo es (son tablas distintas), y para esos casos el vínculo
  /// se busca por [personaAsignadaCi].
  final String personaAsignadaId;

  /// `persona` o `torpedo`.
  final String personaAsignadaTipo;

  final String personaAsignadaNombre;
  final String? personaAsignadaCi;

  /// Solapín público de la persona asignada. Viene vacío en los torpedos.
  final String? personaAsignadaSolapin;

  /// Código de la estructura de la persona (`CDFB107`). Ojo: no es el nombre
  /// de la estructura que usa el catálogo de personas en `area`.
  final String? personaAsignadaEstructura;

  /// Ventana de configuración de la tarjeta. Solo se muestra: hoy hay tarjetas
  /// con la ventana vencida que el servidor sigue sirviendo como activas, así
  /// que usarla para denegar el pase dejaría fuera a casi todo el mundo.
  final DateTime? fechaInicioConfiguracion;
  final DateTime? fechaFinConfiguracion;

  /// Cantidad de configuraciones activas (comidas habilitadas). Informativo.
  final int configuracionesActivas;

  /// Nombres de los eventos configurados (`Desayuno`, `Almuerzo`, `Comida`).
  final List<String> eventosConfiguracion;

  const Tarjeta({
    required this.id,
    required this.codigo,
    required this.numeroSerie,
    required this.estadoNombre,
    required this.tipoNombre,
    this.activo = true,
    this.asignacionId,
    this.personaAsignadaId = '',
    this.personaAsignadaTipo = '',
    this.personaAsignadaNombre = '',
    this.personaAsignadaCi,
    this.personaAsignadaSolapin,
    this.personaAsignadaEstructura,
    this.fechaInicioConfiguracion,
    this.fechaFinConfiguracion,
    this.configuracionesActivas = 0,
    this.eventosConfiguracion = const [],
  });

  /// true si la tarjeta está asignada a una persona del catálogo de personas
  /// (y no a un torpedo, que vive en otra tabla y con otros ids).
  bool get esDePersona => personaAsignadaTipo == 'persona';

  /// Lee un registro del API y también el que la app guarda en disco: el mapa
  /// que escribe [toMap] usa las mismas claves que el servidor, así que un
  /// solo lector sirve para los dos caminos.
  factory Tarjeta.fromMap(Map<String, dynamic> map) {
    return Tarjeta(
      id: _entero(map['id']),
      codigo: _texto(map['codigo']),
      numeroSerie: _texto(map['numeroSerie']),
      estadoNombre: _texto(map['estadoTarjetaNombre']),
      tipoNombre: _texto(map['tipoTarjetaNombre']),
      activo: map['activo'] as bool? ?? true,
      asignacionId: map['asignacionId'] == null
          ? null
          : _entero(map['asignacionId']),
      // Puede venir como hash (String) o como entero: el índice de búsqueda y
      // la comparación con el catálogo de personas trabajan siempre en texto.
      personaAsignadaId: _texto(map['personaAsignadaId']),
      personaAsignadaTipo: _texto(map['personaAsignadaTipo']),
      personaAsignadaNombre: _texto(map['personaAsignadaNombre']),
      personaAsignadaCi: _textoONulo(map['personaAsignadaCi']),
      personaAsignadaSolapin: _textoONulo(map['personaAsignadaSolapin']),
      personaAsignadaEstructura: _textoONulo(map['personaAsignadaEstructura']),
      fechaInicioConfiguracion: _fechaDesdeApi(
        map['fechaInicioConfiguracion'],
      ),
      fechaFinConfiguracion: _fechaDesdeApi(map['fechaFinConfiguracion']),
      configuracionesActivas: _entero(map['configuracionesActivas']),
      eventosConfiguracion: _eventos(map['eventosConfiguracion']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'codigo': codigo,
      'numeroSerie': numeroSerie,
      'estadoTarjetaNombre': estadoNombre,
      'tipoTarjetaNombre': tipoNombre,
      'activo': activo,
      'asignacionId': asignacionId,
      'personaAsignadaId': personaAsignadaId,
      'personaAsignadaTipo': personaAsignadaTipo,
      'personaAsignadaNombre': personaAsignadaNombre,
      'personaAsignadaCi': personaAsignadaCi,
      'personaAsignadaSolapin': personaAsignadaSolapin,
      'personaAsignadaEstructura': personaAsignadaEstructura,
      'tienePersonaAsignada': personaAsignadaId.isNotEmpty,
      'fechaInicioConfiguracion': _fechaParaApi(fechaInicioConfiguracion),
      'fechaFinConfiguracion': _fechaParaApi(fechaFinConfiguracion),
      'configuracionesActivas': configuracionesActivas,
      'eventosConfiguracion': [
        for (final evento in eventosConfiguracion) {'nombre': evento},
      ],
    };
  }

  static String _texto(Object? valor) => valor?.toString().trim() ?? '';

  static String? _textoONulo(Object? valor) {
    final texto = _texto(valor);
    return texto.isEmpty ? null : texto;
  }

  static int _entero(Object? valor) {
    if (valor is int) return valor;
    return int.tryParse(valor?.toString() ?? '') ?? 0;
  }

  /// El API entrega la fecha sin hora (`2026-10-25`). Sin hora ni zona no hay
  /// ambigüedad: se parsea tal cual y se compara por día.
  static DateTime? _fechaDesdeApi(Object? valor) {
    final texto = _texto(valor);
    if (texto.isEmpty) return null;
    return DateTime.tryParse(texto);
  }

  static String? _fechaParaApi(DateTime? fecha) {
    if (fecha == null) return null;
    final mes = fecha.month.toString().padLeft(2, '0');
    final dia = fecha.day.toString().padLeft(2, '0');
    return '${fecha.year}-$mes-$dia';
  }

  static List<String> _eventos(Object? valor) {
    if (valor is! List) return const [];
    return [
      for (final item in valor)
        if (item is Map && item['nombre'] != null) _texto(item['nombre'])
        else if (item is String) item.trim(),
    ];
  }
}

/// Tarjeta que el operador acaba de escanear, ya cruzada con el catálogo de
/// personas.
///
/// [persona] es la persona dueña de la tarjeta cuando se pudo resolver:
/// - tarjetas de tipo `persona`: se busca por su id en el catálogo;
/// - tarjetas de tipo `torpedo`: sus ids no existen en el catálogo de
///   personas, así que se busca por CI.
///
/// Sin [persona] la tarjeta se registra igual (el nombre y la CI vienen en la
/// propia tarjeta), pero no hay foto ni categoría de residencia que mostrar.
class TarjetaEscaneada {
  final Tarjeta tarjeta;
  final Persona? persona;

  const TarjetaEscaneada({required this.tarjeta, this.persona});
}
