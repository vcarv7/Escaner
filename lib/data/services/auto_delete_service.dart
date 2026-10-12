import '../../domain/entities/scan_record.dart';

class AutoDeleteNotification {
  /// Registros que se quedaron sin escaneos vivos y se eliminaron.
  final int itemsEliminados;

  /// Escaneos (EventoScan) que superaron los 30 días y se podaron.
  final int eventosPodados;

  final List<ScanRecord> recordsRestantes;

  const AutoDeleteNotification({
    required this.itemsEliminados,
    required this.eventosPodados,
    required this.recordsRestantes,
  });
}

class AutoDeleteService {
  /// Cada escaneo vive 30 días desde SU fecha: los vencidos se podan del
  /// registro, y el solapín desaparece cuando se queda sin ninguno.
  ///
  /// Acá no hay timers ni papelera: la revisión periódica la agenda
  /// `ScanProvider` (init + cada hora) y este método es puro.
  static const int _diasDeVida = 30;

  static AutoDeleteNotification revisarScanRecords(List<ScanRecord> records) {
    final ahora = DateTime.now();

    final List<ScanRecord> recordsRestantes = [];
    int itemsEliminados = 0;
    int eventosPodados = 0;

    for (final record in records) {
      final frescos = record.eventos
          .where((e) => ahora.difference(e.timestamp).inDays < _diasDeVida)
          .toList();
      eventosPodados += record.eventos.length - frescos.length;

      if (frescos.isEmpty) {
        itemsEliminados++;
        continue;
      }
      recordsRestantes.add(
        frescos.length == record.eventos.length
            ? record
            : record.copyWith(eventos: frescos),
      );
    }

    return AutoDeleteNotification(
      itemsEliminados: itemsEliminados,
      eventosPodados: eventosPodados,
      recordsRestantes: recordsRestantes,
    );
  }
}
