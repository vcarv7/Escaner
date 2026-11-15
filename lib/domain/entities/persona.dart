class Persona {
  final String idPersona;
  final String codigoSolapin;
  final String solapin;
  final String nombreCompleto;

  /// Área/organización de la persona: el `nombreEstructura` que entrega el
  /// listado del API. La usa el export de la lista de accesos.
  final String area;

  /// Categoría de residencia: 1 = interno, 2 = externo.
  ///
  /// `null` = no lo trae. El backend cuenta la residencia desconocida como
  /// EXTERNA ("an unknown residence counts as externo", en el parte diario),
  /// así que aquí no se rellena con 1: un `?? 1` marcaba interno a todo el que
  /// viniera sin el campo.
  final int? categoriaResidente;

  /// Id de la categoría de persona (`NCategoria`): 1 = estudiante, 2 =
  /// trabajador, 5 = familiar, 28 = torpedo, y las demás del nomenclador
  /// (visitante, profesor, directivo...). Viene del API como `categoria`.
  ///
  /// Solo es un id: el nombre se resuelve con el nomenclador que se descarga en
  /// la misma sincronización (`CategoriaCacheService`).
  final int? categoriaId;

  /// CI (cédula de identidad) de la persona. Sus primeros 6 dígitos son la
  /// fecha de nacimiento (`YYMMDD`): de ahí sale la edad que muestra la card.
  /// Viene del API y se guarda en el caché con el resto del catálogo.
  final String? ci;

  /// URL de la foto mini de Fototeca (relativa al backend o absoluta). La
  /// resuelve el servicio de fotos; sin red o sin foto se usa el placeholder.
  final String? fotoUrl;

  const Persona({
    required this.idPersona,
    required this.codigoSolapin,
    required this.solapin,
    required this.nombreCompleto,
    this.area = '',
    this.categoriaResidente,
    this.categoriaId,
    this.ci,
    this.fotoUrl,
  });

  factory Persona.fromMap(Map<String, dynamic> map) {
    return Persona(
      idPersona: map['idPersona'] as String? ?? '',
      codigoSolapin: map['codigoSolapin'] as String? ?? '',
      solapin: map['solapin'] as String? ?? '',
      nombreCompleto: map['nombreCompleto'] as String? ?? '',
      area: map['area'] as String? ?? '',
      categoriaResidente: map['categoriaResidente'] as int?,
      categoriaId: map['categoriaId'] as int?,
      ci: map['ci'] as String?,
      fotoUrl: map['fotoUrl'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'idPersona': idPersona,
      'codigoSolapin': codigoSolapin,
      'solapin': solapin,
      'nombreCompleto': nombreCompleto,
      'area': area,
      'categoriaResidente': categoriaResidente,
      'categoriaId': categoriaId,
      'ci': ci,
      'fotoUrl': fotoUrl,
    };
  }
}
