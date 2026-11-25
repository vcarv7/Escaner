import 'scan_record.dart';

/// Un acceso de la lista de Reporte: una persona, un día y un evento.
///
/// `ScanRecord` acumula TODOS los intentos de una persona, así que una lista
/// de registros muestra una sola tarjeta por persona (la del último intento del
/// filtro) y esconde los pases de los demás días. El "Modelo de Torpedos y
/// Autorizos" deduplica por (persona, evento, día): este es ese mismo par
/// registro/intento, para que la pantalla y el PDF cuenten lo mismo.
class AccesoItem {
  /// Registro de la persona (identidad, tipo de credencial, categoría).
  final ScanRecord record;

  /// Intento que fecha y describe la tarjeta: el último del grupo que matchea
  /// el filtro. `null` solo en registros viejos sin eventos.
  final EventoScan? intento;

  /// Instante por el que se ordena la lista (el del [intento], o el del
  /// escaneo en los registros sin eventos).
  final DateTime clave;

  /// true si el grupo tiene algún pase manual concedido. El torpedo del
  /// resumen se cuenta por acceso y no por la referencia: un duplicado
  /// denegado después no borra el pase que sí cogió comida.
  final bool tienePaseManualValido;

  const AccesoItem({
    required this.record,
    required this.clave,
    this.intento,
    this.tienePaseManualValido = false,
  });
}
