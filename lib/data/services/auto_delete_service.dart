import '../../domain/entities/scan_record.dart';

class AutoDeleteNotification {
  final int itemsMovidosAPapelera;
  final int itemsEliminados;
  final List<ScanRecord> recordsRestantes;
  final List<ScanRecord> trashActualizada;

  const AutoDeleteNotification({
    required this.itemsMovidosAPapelera,
    required this.itemsEliminados,
    required this.recordsRestantes,
    required this.trashActualizada,
  });
}

class AutoDeleteService {
  static const int _diasHastaPapelera = 15;
  static const int _diasHastaEliminar = 30;

  /// Mueve a papelera lo que lleva ≥15 días sin actividad y elimina de la
  /// papelera lo que lleva ≥30. La antigüedad se mide por `ultimoEscaneo`:
  /// un registro que se sigue escaneando a diario no expira.
  ///
  /// Acá no hay timers ni streams: la revisión periódica la agenda
  /// `ScanProvider` (init + cada hora) y este método es puro.
  static AutoDeleteNotification revisarScanRecords(
    List<ScanRecord> records,
    List<ScanRecord> trashRecords,
  ) {
    final ahora = DateTime.now();

    final List<ScanRecord> recordsRestantes = [];
    final List<ScanRecord> trashActualizada = List<ScanRecord>.from(trashRecords);
    int itemsMovidos = 0;
    int itemsEliminados = 0;

    for (final record in records) {
      final dias = ahora.difference(record.ultimoEscaneo).inDays;
      if (dias >= _diasHastaPapelera) {
        final yaEnTrash = trashActualizada.any(
          (t) => t.id == record.id,
        );
        if (!yaEnTrash) {
          trashActualizada.add(record);
          itemsMovidos++;
        }
      } else {
        recordsRestantes.add(record);
      }
    }

    final int antes = trashActualizada.length;
    trashActualizada.removeWhere(
      (t) => ahora.difference(t.ultimoEscaneo).inDays >= _diasHastaEliminar,
    );
    itemsEliminados = antes - trashActualizada.length;

    return AutoDeleteNotification(
      itemsMovidosAPapelera: itemsMovidos,
      itemsEliminados: itemsEliminados,
      recordsRestantes: recordsRestantes,
      trashActualizada: trashActualizada,
    );
  }
}
