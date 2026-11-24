import '../../domain/entities/scan_record.dart';
import 'storage_service.dart';

/// Persistencia de los escaneos.
///
/// `ScanProvider` habla con esta interfaz y no con `StorageService` directo
/// para que los tests de integración puedan usar un almacén en memoria sin
/// tocar el almacenamiento seguro del dispositivo.
abstract class ScanRecordStore {
  Future<List<ScanRecord>> load();
  Future<bool> save(List<ScanRecord> records);
  Future<bool> clear();
}

/// Implementación real: el almacenamiento seguro de la app.
class SecureScanRecordStore implements ScanRecordStore {
  const SecureScanRecordStore();

  @override
  Future<List<ScanRecord>> load() => StorageService.loadRecords();

  @override
  Future<bool> save(List<ScanRecord> records) =>
      StorageService.saveRecords(records);

  @override
  Future<bool> clear() => StorageService.clearRecords();
}
