import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/data/services/json_import_service.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';

Uint8List bytes(Object value) =>
    Uint8List.fromList(utf8.encode(jsonEncode(value)));

Map<String, dynamic> envelope(List<Map<String, dynamic>> accesos) => {
  'formato': 'siga-lista-accesos',
  'version': 1,
  'accesos': accesos,
};

Map<String, dynamic> fila({
  String? solapin = 'T103602',
  String? evento = 'Doble almuerzo',
  String? fecha = '2026-10-26',
  String? hora = '12:34:56',
  String? estado = 'Acceso',
}) => {
  'solapin': ?solapin,
  'evento': ?evento,
  'fecha': ?fecha,
  'hora': ?hora,
  'nombre': 'Ana Pérez',
  'area': 'Informática',
  'puerta': '121',
  'estado': ?estado,
};

void main() {
  group('JsonImportService.parse', () {
    test('lee el sobre versionado con todos los campos', () {
      final result = JsonImportService.parse(bytes(envelope([fila()])))!;

      final f = result.filas.single;
      expect(result.invalidas, 0);
      expect(f.credencial, 'T103602');
      expect(f.nombre, 'Ana Pérez');
      expect(f.area, 'Informática');
      expect(f.evento, Evento.almuerzoDoble);
      expect(f.timestamp, DateTime(2026, 10, 26, 12, 34, 56));
      expect(f.puerta, '121');
      expect(f.status, ScanStatus.reserved);
    });

    test('acepta un array plano', () {
      final result = JsonImportService.parse(bytes([fila()]))!;
      expect(result.filas, hasLength(1));
    });

    test('rechaza formato o versión incorrectos', () {
      expect(
        JsonImportService.parse(
          bytes({'formato': 'otro', 'version': 1, 'accesos': []}),
        ),
        isNull,
      );
      expect(
        JsonImportService.parse(
          bytes({'formato': 'siga-lista-accesos', 'version': 2, 'accesos': []}),
        ),
        isNull,
      );
    });

    test('rechaza JSON malformado', () {
      expect(
        JsonImportService.parse(Uint8List.fromList(utf8.encode('{'))),
        isNull,
      );
    });

    test('cuenta las filas inválidas y conserva las válidas', () {
      final result = JsonImportService.parse(
        bytes(
          envelope([
            fila(),
            fila(solapin: ''),
            fila(evento: 'Merienda'),
            fila(fecha: '2026-02-31'),
            fila(hora: '25:99'),
            {'nombre': 'sin campos'},
          ]),
        ),
      )!;

      expect(result.filas, hasLength(1));
      expect(result.invalidas, 5);
    });

    test('estado Denegado y alias legado credencial', () {
      final denegado = JsonImportService.parse(
        bytes(envelope([fila(estado: 'Denegado', solapin: 'f1')])),
      )!;
      expect(denegado.filas.single.status, ScanStatus.denied);
      expect(denegado.filas.single.credencial, 'F1');

      final legacy = Map<String, dynamic>.from(fila())
        ..remove('solapin')
        ..['credencial'] = 'T9';
      final result = JsonImportService.parse(bytes(envelope([legacy])))!;
      expect(result.filas.single.credencial, 'T9');
    });

    test('ignora campos desconocidos y sin estado queda Acceso', () {
      final item = Map<String, dynamic>.from(fila())..['extra'] = 'x';
      final result = JsonImportService.parse(bytes(envelope([item])))!;
      expect(result.filas.single.status, ScanStatus.reserved);
    });

    test('accesos vacío devuelve una lista vacía', () {
      final result = JsonImportService.parse(bytes(envelope([])))!;
      expect(result.filas, isEmpty);
      expect(result.invalidas, 0);
    });
  });
}
