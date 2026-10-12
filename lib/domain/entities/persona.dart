class Persona {
  final String idPersona;
  final String codigoSolapin;
  final String solapin;
  final String nombreCompleto;

  /// Área/organización de la persona: el `nombreEstructura` que entrega el
  /// listado del API. La usa el export de la lista de accesos.
  final String area;

  final int categoriaResidente;

  const Persona({
    required this.idPersona,
    required this.codigoSolapin,
    required this.solapin,
    required this.nombreCompleto,
    this.area = '',
    this.categoriaResidente = 1,
  });

  factory Persona.fromMap(Map<String, dynamic> map) {
    return Persona(
      idPersona: map['idPersona'] as String? ?? '',
      codigoSolapin: map['codigoSolapin'] as String? ?? '',
      solapin: map['solapin'] as String? ?? '',
      nombreCompleto: map['nombreCompleto'] as String? ?? '',
      area: map['area'] as String? ?? '',
      categoriaResidente: map['categoriaResidente'] as int? ?? 1,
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
    };
  }
}
