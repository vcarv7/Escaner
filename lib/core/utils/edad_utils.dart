/// Edad de la persona a partir del CI (cédula de identidad).
///
/// El CI cubano son 9 dígitos y los primeros 6 son la fecha de nacimiento en
/// formato `YYMMDD`: "010426" es 2001-04-26. Con eso sale la edad en años sin
/// pedirle un campo nuevo al backend.
///
/// Es una función pura: si el CI no tiene el formato o la fecha no existe,
/// devuelve `null` y la UI omite la edad (no se inventa nada).
class EdadUtils {
  const EdadUtils._();

  /// Dígitos de un CI: 9 (6 de fecha + 3 de serie).
  static const int _largoCi = 9;

  /// Edad mínima que se acepta como creíble. Por debajo se prueba la
  /// lectura del siglo anterior: un CI "26..." puede ser de 2026 o de 1926.
  static const int _edadMinima = 15;

  /// Edad máxima: por encima, el CI no es de una persona real.
  static const int _edadMaxima = 120;

  /// Edad en años de la persona con el CI [ci], o `null` si no se puede saber.
  ///
  /// [hoy] es inyectable para poder testear sin depender del reloj.
  static int? edadDesdeCi(String? ci, {DateTime? hoy}) {
    if (ci == null) return null;
    final digitos = ci.replaceAll(RegExp(r'\D'), '');
    for (final candidato in _candidatos(digitos)) {
      final edad = _edadDe(candidato, hoy ?? DateTime.now());
      if (edad != null) return edad;
    }
    return null;
  }

  /// Lecturas posibles de un CI con 10 dígitos: puede venir con un 0 adelante
  /// o con un dígito de control al final. Se prueban las dos y gana la que
  /// da una fecha válida.
  static List<String> _candidatos(String digitos) {
    if (digitos.length == _largoCi) return [digitos];
    if (digitos.length == _largoCi + 1) {
      final inicio = digitos.substring(0, _largoCi);
      final fin = digitos.substring(1);
      return inicio == fin ? [inicio] : [inicio, fin];
    }
    return const [];
  }

  /// Edad de un CI de 9 dígitos, o `null` si la fecha no existe o la edad
  /// no es creíble.
  static int? _edadDe(String digitos, DateTime referencia) {
    final anioCorto = int.parse(digitos.substring(0, 2));
    final mes = int.parse(digitos.substring(2, 4));
    final dia = int.parse(digitos.substring(4, 6));
    if (mes < 1 || mes > 12 || dia < 1 || dia > 31) return null;

    // El CI no dice el siglo: "01" es 2001 y "79" es 1979. Se prueba el
    // siglo más reciente y, si de ahí saliera una edad inverosímil, el
    // anterior.
    for (final nacimiento in [
      _fecha(2000 + anioCorto, mes, dia),
      _fecha(1900 + anioCorto, mes, dia),
    ]) {
      if (nacimiento == null) continue;
      if (nacimiento.isAfter(referencia)) continue;
      final edad = _edadEntre(nacimiento, referencia);
      if (edad < _edadMinima || edad > _edadMaxima) continue;
      return edad;
    }
    return null;
  }

  /// La fecha solo existe si no se desborda: el 30 de febrero no.
  static DateTime? _fecha(int anio, int mes, int dia) {
    final fecha = DateTime(anio, mes, dia);
    if (fecha.year != anio || fecha.month != mes || fecha.day != dia) {
      return null;
    }
    return fecha;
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
