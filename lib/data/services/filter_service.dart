import '../../domain/entities/scan_record.dart';
import '../../presentation/providers/settings_provider.dart';

class FilterService {
  static List<ScanRecord> aplicarFiltros(List<ScanRecord> records, FiltroData filtro) {
    return records.where((record) {
      final fechaValida = filtro.fechaEnRango(record.scannedAt);

      // Listas vacías = sin filtro. Con valores: OR dentro de la dimensión
      // (basta que coincida uno) y AND entre dimensiones.
      final coincideEvento = filtro.eventos.isEmpty ||
          record.eventos.any((e) => filtro.eventos.contains(e.evento));
      final coincidePuerta = filtro.puertas.isEmpty ||
          record.eventos.any((e) => filtro.puertas.contains(e.puerta));

      return fechaValida && coincideEvento && coincidePuerta;
    }).toList();
  }
}
