/// Normaliza un texto para compararlo sin depender de mayúsculas ni tildes.
///
/// Los tipos de tarjeta son texto libre del nomenclador del servidor ("Nuevo
/// Ingreso", "nuevo ingreso", "Nuévo Ingreso"): comparar el string crudo dejaría
/// valores distintos para el mismo tipo y el filtro no encontraría nada.
String normalizarTexto(String? valor) {
  final texto = (valor ?? '').trim().toLowerCase();
  const conTilde = 'áàäâãéèëêíìïîóòöôõúùüûñç';
  const sinTilde = 'aaaaaeeeeiiiiooooouuuunc';
  final buffer = StringBuffer();
  for (final rune in texto.runes) {
    final caracter = String.fromCharCode(rune);
    final indice = conTilde.indexOf(caracter);
    buffer.write(indice >= 0 ? sinTilde[indice] : caracter);
  }
  return buffer.toString();
}
