import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/data/services/storage_service.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';

void main() {
  Map<String, dynamic> recordJson({String status = 'reserved'}) => {
        'id': 'id-1',
        'code': 'ABC123',
        'type': 'solapine',
        'scannedAt': DateTime(2026, 10, 9, 8, 0).toIso8601String(),
        'personaId': '1',
        'personaSolapine': '001',
        'personaNombre': 'Juan Perez',
        'categoriaResidente': 1,
        'eventos': [
          {
            'evento': 'desayuno',
            'timestamp': DateTime(2026, 10, 9, 8, 0).toIso8601String(),
            'puerta': '111',
            'status': 'reserved',
          },
        ],
        'status': status,
        'isDuplicate': false,
      };

  group('StorageService.parsePayload', () {
    test('descarta un registro corrupto y conserva los buenos', () {
      final payload = json.encode([recordJson(), {'id': 'roto'}]);
      final result = StorageService.parsePayload(payload);

      expect(result.records, hasLength(1));
      expect(result.records.single.code, 'ABC123');
      expect(result.corruptRaw, isNull);
    });

    test('status desconocido cae a reserved sin lanzar', () {
      final payload = json.encode([recordJson(status: 'estado-raro')]);
      final result = StorageService.parsePayload(payload);

      expect(result.records.single.status, ScanStatus.reserved);
    });

    test('payload que no es JSON devuelve el crudo para respaldo', () {
      final result = StorageService.parsePayload('{esto no es json');

      expect(result.records, isEmpty);
      expect(result.corruptRaw, '{esto no es json');
    });

    test('JSON válido que no es lista también devuelve crudo', () {
      final result = StorageService.parsePayload('{"a": 1}');

      expect(result.records, isEmpty);
      expect(result.corruptRaw, '{"a": 1}');
    });

    test('lista vacía devuelve vacío sin respaldo', () {
      final result = StorageService.parsePayload('[]');

      expect(result.records, isEmpty);
      expect(result.corruptRaw, isNull);
    });
  });
}
