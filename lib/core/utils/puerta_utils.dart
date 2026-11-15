/// Datos que se deducen del número de puerta.
class PuertaUtils {
  const PuertaUtils._();

  /// Complejo y comedor codificados en el número de puerta: `'121'` → `'CC1'`
  /// y `'C2'`. Sin número válido (dato viejo) ambas celdas quedan vacías.
  static (String complejo, String comedor) complejoYComedor(String? puerta) {
    final numero = (puerta ?? '').trim();
    if (numero.length < 2) return ('', '');
    final complejo = int.tryParse(numero[0]);
    final comedor = int.tryParse(numero[1]);
    if (complejo == null || comedor == null) return ('', '');
    return ('CC$complejo', 'C$comedor');
  }
}
