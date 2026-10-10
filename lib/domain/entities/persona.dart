class Persona {
  final String idPersona;
  final String codigoSolapin;
  final String solapin;
  final String nombreCompleto;
  final int categoriaResidente;

  /// Foto de la persona en el backend (null = no tiene foto, es normal).
  /// Es una URL, no los bytes: la descarga y cachea `PersonPhotoService`.
  final String? fotoUrl;

  const Persona({
    required this.idPersona,
    required this.codigoSolapin,
    required this.solapin,
    required this.nombreCompleto,
    this.categoriaResidente = 1,
    this.fotoUrl,
  });

  factory Persona.fromMap(Map<String, dynamic> map) {
    return Persona(
      idPersona: map['idPersona'] as String? ?? '',
      codigoSolapin: map['codigoSolapin'] as String? ?? '',
      solapin: map['solapin'] as String? ?? '',
      nombreCompleto: map['nombreCompleto'] as String? ?? '',
      categoriaResidente: map['categoriaResidente'] as int? ?? 1,
      // toString() defensivo: la caché vieja no trae la clave y un valor con
      // tipo raro no debe tumbar la carga completa del catálogo.
      fotoUrl: map['fotoUrl']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'idPersona': idPersona,
      'codigoSolapin': codigoSolapin,
      'solapin': solapin,
      'nombreCompleto': nombreCompleto,
      'categoriaResidente': categoriaResidente,
      'fotoUrl': fotoUrl,
    };
  }
}
