import '../../domain/entities/scan_record.dart';
import '../constants/app_constants.dart';

class ValidationUtils {
  static int get minLength => AppConstants.minCodeLength;
  static int get maxLength => AppConstants.maxCodeLength;

  /// Prefijo de los códigos de tarjeta de alimentación (`TAE0DDBJX20`).
  ///
  /// Medido contra el servidor de preview: los 520 códigos activos son `TA` +
  /// 9 alfanuméricos, y ninguno de los 6247 `codigoSolapin` ni de los 6244
  /// solapines públicos empieza por `TA`. Sin colisiones, el prefijo sirve para
  /// clasificar un código que **no está en ningún catálogo**, que es el único
  /// caso en que hay que adivinar: si la tarjeta está en el catálogo la
  /// encuentra su índice y el tipo sale del propio catálogo.
  static const String prefijoTarjeta = 'TA';

  // Solapín: longitud válida + contiene al menos un dígito.
  static bool isValidSolapine(String value) {
    if (value.isEmpty) return false;
    final length = value.length;
    if (length < minLength || length > maxLength) return false;
    return RegExp(r'[0-9]').hasMatch(value);
  }

  /// Código con forma de tarjeta de alimentación: `TA` + 9 alfanuméricos.
  ///
  /// Antes una tarjeta era "un código de puras letras": esa regla no describía
  /// ninguna tarjeta real. Los códigos del servidor son alfanuméricos y llevan
  /// dígitos, así que la forma se reconoce por el prefijo y el largo.
  static bool esCodigoTarjeta(String value) {
    final codigo = value.trim().toUpperCase();
    if (codigo.length != AppConstants.longitudCodigoTarjeta) return false;
    if (!codigo.startsWith(prefijoTarjeta)) return false;
    return RegExp(r'^[A-Z0-9]+$').hasMatch(codigo);
  }

  static bool isValidCode(String value) {
    return isValidSolapine(value) || esCodigoTarjeta(value);
  }

  /// Tipo de credencial que se le asigna a un código cuando se registra fuera
  /// del catálogo (ingreso manual de un torpedo). Con el código en el catálogo
  /// manda el catálogo, no esta heurística.
  static ScanType detectType(String code) {
    return esCodigoTarjeta(code) ? ScanType.tarjeta : ScanType.solapine;
  }

  /// Devuelve el mensaje unificado de rechazo o `null` si el código es válido.
  static String? validateCode(String code) {
    if (code.isEmpty || code.length < minLength || code.length > maxLength) {
      return AppConstants.solapinInvalidoMensaje;
    }
    return null;
  }
}
