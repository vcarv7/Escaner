class Persona {
  final String idPersona;
  final String codigoSolapin;
  final String solapin;
  final String nombreCompleto;

  /// Área/organización de la persona: el `nombreEstructura` que entrega el
  /// listado del API. La usa el export de la lista de accesos.
  final String area;

  final int categoriaResidente;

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
    this.categoriaResidente = 1,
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
      categoriaResidente: map['categoriaResidente'] as int? ?? 1,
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
      'ci': ci,
      'fotoUrl': fotoUrl,
    };
  }
}
