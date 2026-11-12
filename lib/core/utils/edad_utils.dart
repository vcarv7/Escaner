/// Edad de la persona a partir del CI (cédula de identidad).
///
/// El CI de este sistema es de 11 dígitos: los primeros 6 son la fecha de
/// nacimiento en formato `YYMMDD` ("010426" es 2001-04-26), el dígito 7 dice
/// el siglo y los 4 últimos son la serie.
///
/// El dígito de siglo va DESPUÉS de la fecha: 0-5 son los 1900, 6-8 los 2000
/// y 9 los 1800. Es el mismo criterio que usa el backend en
/// `edad_desde_ci` (`apps/reportes/services/parte_diario_service.py`), que es
/// el que separa niños de adultos en el reporte diario: la app y el reporte
/// tienen que dar la misma edad para la misma persona.
///
/// No se filtra la edad por rango: si el CI codifica una fecha, esa es la
/// edad. Un filtro escondería a los menores de 15 que el backend sí cuenta
/// como niños.
///
/// Es una función pura: si el CI no tiene el formato o la fecha no existe,
/// devuelve `null` y la UI omite la edad (no se inventa nada).
class EdadUtils {
  const EdadUtils._();

  /// Dígitos mínimos de un CI legible: 6 de fecha + 1 de siglo.
  static const int _largoMinimo = 7;

  /// Posición del dígito de siglo dentro del CI.
  static const int _posSiglo = 6;

  /// Edad en años de la persona con el CI [ci], o `null` si no se puede saber.
  ///
  /// [hoy] es inyectable para poder testear sin depender del reloj.
  static int? edadDesdeCi(String? ci, {DateTime? hoy}) {
    if (ci == null) return null;
    final digitos = ci.replaceAll(RegExp(r'\D'), '');
    if (digitos.length < _largoMinimo) return null;

    final siglo = _siglo(int.parse(digitos.substring(_posSiglo, _posSiglo + 1)));
    final anio = siglo + int.parse(digitos.substring(0, 2));
    final mes = int.parse(digitos.substring(2, 4));
    final dia = int.parse(digitos.substring(4, 6));
    if (mes < 1 || mes > 12 || dia < 1 || dia > 31) return null;

    // La fecha solo existe si no se desborda: el 30 de febrero no.
    final nacimiento = DateTime(anio, mes, dia);
    if (nacimiento.year != anio ||
        nacimiento.month != mes ||
        nacimiento.day != dia) {
      return null;
    }

    final referencia = hoy ?? DateTime.now();
    if (nacimiento.isAfter(referencia)) return null;
    return _edadEntre(nacimiento, referencia);
  }

  /// Siglo según el dígito del CI: 0-5 son los 1900, 6-8 los 2000 y 9 los 1800.
  static int _siglo(int digito) {
    if (digito <= 5) return 1900;
    if (digito <= 8) return 2000;
    return 1800;
  }

  /// Años cumplidos entre [nacimiento] y [referencia].
  static int _edadEntre(DateTime nacimiento, DateTime referencia) {
    var edad = referencia.year - nacimiento.year;
    final cumplio = referencia.month > nacimiento.month ||
        (referencia.month == nacimiento.month &&
            referencia.day >= nacimiento.day);
    if (!cumplio) edad--;
    return edad;
  }
}
