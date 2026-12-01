import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ScanRecord con tarjeta de alimentación', () {
    ScanRecord registro() => ScanRecord(
      id: 'r1',
      code: 'TAE0DDBJX20',
      type: ScanType.tarjeta,
      scannedAt: DateTime(2026, 11, 26, 12, 30),
      personaId: '0fa9dce430598b4a2d26fb6e9ce1320a',
      personaSolapine: 'TAE0DDBJX20',
      personaNombre: 'Meliza Diaz Blanco',
      personaCi: '08010762517',
      tarjetaId: '1632',
      tarjetaEstado: 'Con Acceso',
      tarjetaTipo: 'Nuevo Ingreso',
      tarjetaVence: DateTime(2026, 10, 25),
      eventos: [
        EventoScan(
          evento: Evento.desayuno,
          timestamp: DateTime(2026, 11, 26, 12, 30),
          puerta: '111',
        ),
      ],
      status: ScanStatus.reserved,
    );

    test('el JSON guarda y devuelve los datos de la tarjeta', () {
      final original = registro();
      final restaurado = ScanRecord.fromJson(original.toJson());

      expect(restaurado.type, ScanType.tarjeta);
      expect(restaurado.esTarjeta, isTrue);
      expect(restaurado.tarjetaId, '1632');
      expect(restaurado.tarjetaEstado, 'Con Acceso');
      expect(restaurado.tarjetaTipo, 'Nuevo Ingreso');
      expect(restaurado.tarjetaVence, DateTime(2026, 10, 25));
      expect(restaurado.tieneDatosTarjeta, isTrue);
    });

    // Un registro guardado antes de que existieran las tarjetas no trae las
    // claves nuevas: tiene que leerse igual, sin datos de tarjeta.
    test('un registro viejo sin esos campos se lee sin datos de tarjeta', () {
      final viejo = ScanRecord.fromJson({
        'id': 'r2',
        'code': 'ABC001',
        'type': 'solapine',
        'scannedAt': '2026-11-26T12:30:00.000Z',
        'personaId': '1',
        'personaSolapine': '001',
        'personaNombre': 'Juan Perez',
        'personaArea': '',
        'personaCi': null,
        'categoriaResidente': null,
        'eventos': <dynamic>[],
        'status': 'reserved',
      });

      expect(viejo.type, ScanType.solapine);
      expect(viejo.tarjetaEstado, isNull);
      expect(viejo.tarjetaTipo, isNull);
      expect(viejo.tarjetaVence, isNull);
      expect(viejo.tieneDatosTarjeta, isFalse);
    });

    test('el JSON de un solapín no arrastra claves de tarjeta', () {
      final solapin = ScanRecord(
        id: 'r3',
        code: 'ABC001',
        type: ScanType.solapine,
        scannedAt: DateTime(2026, 11, 26, 12, 30),
        eventos: const [],
        status: ScanStatus.reserved,
      );

      final json = solapin.toJson();
      expect(json.containsKey('tarjetaEstado'), isFalse);
      expect(json.containsKey('tarjetaTipo'), isFalse);
      expect(json.containsKey('tarjetaVence'), isFalse);
    });
  });
}
