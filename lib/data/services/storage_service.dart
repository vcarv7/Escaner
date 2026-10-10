import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../domain/entities/scan_record.dart';

/// Resultado del parseo de un payload guardado.
class ScanPayloadParseResult {
  final List<ScanRecord> records;

  /// Valor crudo cuando el JSON entero no se pudo interpretar, para que el
  /// llamador lo respalde antes de que un futuro guardado lo sobrescriba.
  final String? corruptRaw;

  const ScanPayloadParseResult({required this.records, this.corruptRaw});
}

class StorageService {
  static const String _recordsKey = 'scanned_records';
  static const String _trashKey = 'trash_records';
  static const String _recordsCorruptKey = 'scanned_records_corrupt_backup';
  static const String _trashCorruptKey = 'trash_records_corrupt_backup';

  static const FlutterSecureStorage _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock,
    ),
  );

  static Future<void> init() async {}

  static Future<List<ScanRecord>> loadRecords() =>
      _loadLenient(_recordsKey, _recordsCorruptKey);

  /// Parseo tolerante: un registro corrupto en medio no bota el resto. Si el
  /// JSON entero no es interpretable, [ScanPayloadParseResult.corruptRaw]
  /// devuelve el valor original para respaldarlo.
  static ScanPayloadParseResult parsePayload(String jsonString) {
    List<dynamic> jsonList;
    try {
      final decoded = json.decode(jsonString);
      if (decoded is! List) {
        throw const FormatException('El payload no es una lista');
      }
      jsonList = decoded;
    } catch (_) {
      return ScanPayloadParseResult(records: const [], corruptRaw: jsonString);
    }

    final records = <ScanRecord>[];
    var descartados = 0;
    for (final item in jsonList) {
      if (item is! Map<String, dynamic>) {
        descartados++;
        continue;
      }
      try {
        records.add(ScanRecord.fromJson(item));
      } catch (_) {
        descartados++;
      }
    }
    if (descartados > 0) {
      debugPrint('StorageService: $descartados registro(s) descartado(s) por datos inválidos');
    }
    return ScanPayloadParseResult(records: records);
  }

  static Future<List<ScanRecord>> _loadLenient(String key, String corruptKey) async {
    try {
      final String? jsonString = await _storage.read(key: key);
      if (jsonString == null || jsonString.isEmpty) return [];

      final result = parsePayload(jsonString);
      if (result.corruptRaw != null) {
        debugPrint('StorageService: $key ilegible; se respalda en $corruptKey');
        try {
          await _storage.write(key: corruptKey, value: result.corruptRaw);
        } catch (e) {
          debugPrint('StorageService: no se pudo respaldar $key: $e');
        }
      }
      return result.records;
    } catch (e) {
      debugPrint('StorageService: error leyendo $key: $e');
      return [];
    }
  }

  static Future<bool> saveRecords(List<ScanRecord> records) async {
    try {
      final jsonList = records.map((r) => r.toJson()).toList();
      await _storage.write(key: _recordsKey, value: json.encode(jsonList));
      return true;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> clearRecords() async {
    try {
      await _storage.delete(key: _recordsKey);
      return true;
    } catch (e) {
      return false;
    }
  }

  static Future<List<ScanRecord>> loadTrash() =>
      _loadLenient(_trashKey, _trashCorruptKey);

  static Future<bool> saveTrash(List<ScanRecord> records) async {
    try {
      final jsonList = records.map((r) => r.toJson()).toList();
      await _storage.write(key: _trashKey, value: json.encode(jsonList));
      return true;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> clearTrash() async {
    try {
      await _storage.delete(key: _trashKey);
      return true;
    } catch (e) {
      return false;
    }
  }
}