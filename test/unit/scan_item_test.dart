import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';
import 'package:escaner_1/domain/entities/evento.dart';

void main() {
  group('ScanRecord', () {
    group('constructor', () {
      test('creates ScanRecord with required fields', () {
        final now = DateTime.now();
        final record = ScanRecord(
          id: 'test-id',
          code: 'ABC123',
          type: ScanType.solapine,
          scannedAt: now,
          eventos: [],
          status: ScanStatus.reserved,
        );

        expect(record.id, equals('test-id'));
        expect(record.code, equals('ABC123'));
        expect(record.type, equals(ScanType.solapine));
        expect(record.scannedAt, equals(now));
        expect(record.eventos, isEmpty);
        expect(record.status, equals(ScanStatus.reserved));
        // Sin residencia conocida no se marca interno.
        expect(record.categoriaResidente, isNull);
      });


    });

    group('copyWith', () {
      test('copia solo el campo indicado y conserva el resto', () {
        final original = ScanRecord(
          id: 'test-id',
          code: 'ABC123',
          type: ScanType.solapine,
          scannedAt: DateTime(2026, 10, 9, 8),
          eventos: const [],
          status: ScanStatus.reserved,
        );
        final newEventos = [
          EventoScan(evento: Evento.almuerzo, timestamp: DateTime(2026, 10, 9, 12)),
        ];

        final conCodigo = original.copyWith(code: 'XYZ789');
        final conEstado = original.copyWith(status: ScanStatus.denied);
        final conEventos = original.copyWith(eventos: newEventos);

        expect(conCodigo.code, equals('XYZ789'));
        expect(conCodigo.type, equals(original.type));
        expect(conCodigo.scannedAt, equals(original.scannedAt));
        expect(conEstado.status, equals(ScanStatus.denied));
        expect(conEstado.code, equals(original.code));
        expect(conEventos.eventos, equals(newEventos));
        expect(conEventos.code, equals(original.code));
      });
    });

    group('toJson/fromJson', () {
      test('serializes and deserializes correctly', () {
        final now = DateTime.now();
        final record = ScanRecord(
          id: 'test-id',
          code: 'ABC123',
          type: ScanType.solapine,
          scannedAt: now,
          personaId: '1',
          personaSolapine: '001',
          personaNombre: 'Juan Perez',
          personaArea: 'Facultad de Tecnologías',
          categoriaResidente: 2,
          eventos: [EventoScan(evento: Evento.almuerzo, timestamp: now, puerta: '111')],
          status: ScanStatus.reserved,
        );

        final json = record.toJson();
        final deserialized = ScanRecord.fromJson(json);

        expect(deserialized.id, equals(record.id));
        expect(deserialized.code, equals(record.code));
        expect(deserialized.type, equals(record.type));
        expect(deserialized.scannedAt, equals(record.scannedAt));
        expect(deserialized.personaId, equals(record.personaId));
        expect(deserialized.personaSolapine, equals(record.personaSolapine));
        expect(deserialized.personaNombre, equals(record.personaNombre));
        expect(deserialized.personaArea, equals(record.personaArea));
        expect(deserialized.categoriaResidente, equals(record.categoriaResidente));
        expect(deserialized.eventos.length, equals(record.eventos.length));
        expect(deserialized.eventos.first.evento, equals(record.eventos.first.evento));
        expect(deserialized.eventos.first.puerta, equals(record.eventos.first.puerta));
        expect(deserialized.status, equals(record.status));
      });
    });

    group('ultimoEscaneo', () {
      test('returns the latest event timestamp, not scannedAt', () {
        final first = DateTime(2026, 10, 9, 8, 0);
        final latest = DateTime(2026, 10, 10, 12, 30);
        final record = ScanRecord(
          id: 'test-id',
          code: 'ABC123',
          type: ScanType.solapine,
          scannedAt: first,
          eventos: [
            EventoScan(evento: Evento.desayuno, timestamp: first),
            EventoScan(evento: Evento.almuerzo, timestamp: latest),
          ],
          status: ScanStatus.reserved,
        );

        expect(record.ultimoEscaneo, equals(latest));
      });

      test('counts denied attempts as activity', () {
        final first = DateTime(2026, 10, 9, 8, 0);
        final denied = DateTime(2026, 10, 9, 9, 15);
        final record = ScanRecord(
          id: 'test-id',
          code: 'ABC123',
          type: ScanType.solapine,
          scannedAt: first,
          eventos: [
            EventoScan(evento: Evento.desayuno, timestamp: first),
            EventoScan(
              evento: Evento.desayuno,
              timestamp: denied,
              status: ScanStatus.denied,
            ),
          ],
          status: ScanStatus.denied,
        );

        expect(record.ultimoEscaneo, equals(denied));
      });

      test('falls back to scannedAt when there are no events', () {
        final now = DateTime(2026, 10, 9, 8, 0);
        final record = ScanRecord(
          id: 'test-id',
          code: 'ABC123',
          type: ScanType.solapine,
          scannedAt: now,
          eventos: [],
          status: ScanStatus.inactive,
        );

        expect(record.ultimoEscaneo, equals(now));
      });
    });
  });

  group('ScanRecord - intentos por día', () {
    ScanRecord conEventos(List<EventoScan> eventos) => ScanRecord(
          id: 'id-1',
          code: 'ABC123',
          type: ScanType.solapine,
          scannedAt: eventos.first.timestamp,
          eventos: eventos,
          status: eventos.last.status,
        );

    EventoScan intento(
      Evento evento,
      DateTime timestamp, {
      ScanStatus status = ScanStatus.reserved,
    }) =>
        EventoScan(evento: evento, timestamp: timestamp, status: status);

    test('vecesEnDiaDe cuenta los pases del mismo evento el mismo día', () {
      final record = conEventos([
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8)),
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8, 5),
            status: ScanStatus.denied),
      ]);

      expect(record.vecesEnDiaDe(record.eventos.last), 2);
    });

    test('vecesEnDiaDe ignora otros días y otros eventos', () {
      final record = conEventos([
        intento(Evento.desayuno, DateTime(2026, 10, 8, 8)),
        intento(Evento.desayuno, DateTime(2026, 10, 8, 8, 5),
            status: ScanStatus.denied),
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8)),
        intento(Evento.almuerzo, DateTime(2026, 10, 9, 12)),
      ]);

      expect(record.vecesEnDiaDe(record.eventos[2]), 1);
      expect(record.vecesEnDiaDe(record.eventos[3]), 1);
    });

    test('denegadosEnDiaDe no cuenta el primer pase válido', () {
      final record = conEventos([
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8)),
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8, 5),
            status: ScanStatus.denied),
      ]);

      // El primer denegado es 1ª vez, no 2ª.
      expect(record.denegadosEnDiaDe(record.eventos.last), 1);
    });

    test('denegadosEnDiaDe cuenta denegados acumulados e ignora otros días',
        () {
      final record = conEventos([
        intento(Evento.desayuno, DateTime(2026, 10, 8, 8)),
        intento(Evento.desayuno, DateTime(2026, 10, 8, 8, 5),
            status: ScanStatus.denied),
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8)),
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8, 5),
            status: ScanStatus.denied),
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8, 9),
            status: ScanStatus.denied),
        intento(Evento.almuerzo, DateTime(2026, 10, 9, 12)),
      ]);

      // Dos denegados de hoy para desayuno; el de ayer y el almuerzo no suman.
      expect(record.denegadosEnDiaDe(record.eventos[4]), 2);
      expect(record.denegadosEnDiaDe(record.eventos[5]), 0);
    });

    test('tieneEventoEnDia mira evento y día a la vez', () {
      final record = conEventos([
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8)),
        intento(Evento.almuerzo, DateTime(2026, 10, 9, 12)),
      ]);

      expect(
        record.tieneEventoEnDia(Evento.desayuno, DateTime(2026, 10, 9)),
        isTrue,
      );
      expect(
        record.tieneEventoEnDia(Evento.comida, DateTime(2026, 10, 9)),
        isFalse,
      );
      expect(
        record.tieneEventoEnDia(Evento.desayuno, DateTime(2026, 10, 8)),
        isFalse,
      );
    });

    test('tieneActividadEnDia usa el último intento del registro', () {
      final record = conEventos([
        intento(Evento.desayuno, DateTime(2026, 10, 8, 8)),
        intento(Evento.almuerzo, DateTime(2026, 10, 9, 12)),
      ]);

      expect(record.tieneActividadEnDia(DateTime(2026, 10, 9)), isTrue);
      expect(record.tieneActividadEnDia(DateTime(2026, 10, 8)), isFalse);
    });

    test('tieneActividadEnDia cae a scannedAt sin eventos', () {
      final record = ScanRecord(
        id: 'id-1',
        code: 'ABC123',
        type: ScanType.solapine,
        scannedAt: DateTime(2026, 10, 9, 8),
        eventos: const [],
        status: ScanStatus.reserved,
      );

      expect(record.tieneActividadEnDia(DateTime(2026, 10, 9)), isTrue);
      expect(record.tieneActividadEnDia(DateTime(2026, 10, 10)), isFalse);
    });

    test('denegadosDelDia cuenta solo los intentos denegados', () {
      final record = conEventos([
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8)),
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8, 5),
            status: ScanStatus.denied),
        intento(Evento.desayunoDoble, DateTime(2026, 10, 9, 8, 30)),
      ]);

      final denegados = record.denegadosDelDia(record.eventos.last);

      expect(denegados, hasLength(1));
      expect(denegados.single.evento, Evento.desayuno);
      // Un solo denegado: el primer pase válido no suma.
      expect(denegados.single.veces, 1);
      expect(denegados.single.ultimo.status, ScanStatus.denied);
    });

    test('denegadosDelDia ignora los denegados de días anteriores', () {
      final record = conEventos([
        intento(Evento.desayuno, DateTime(2026, 10, 8, 8)),
        intento(Evento.desayuno, DateTime(2026, 10, 8, 8, 5),
            status: ScanStatus.denied),
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8)),
      ]);

      expect(record.denegadosDelDia(record.eventos.last), isEmpty);
    });

    test('denegadosDelDia respeta el alcance del filtro', () {
      final record = conEventos([
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8)),
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8, 5),
            status: ScanStatus.denied),
        intento(Evento.desayunoDoble, DateTime(2026, 10, 9, 8, 30)),
      ]);

      expect(
        record.denegadosDelDia(record.eventos.last,
            filtro: [Evento.desayuno]),
        hasLength(1),
      );
      expect(
        record.denegadosDelDia(record.eventos.last,
            filtro: [Evento.desayunoDoble]),
        isEmpty,
      );
    });

    test('ultimoIntentoPara devuelve el último del filtro o el global', () {
      final record = conEventos([
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8)),
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8, 5),
            status: ScanStatus.denied),
        intento(Evento.desayunoDoble, DateTime(2026, 10, 9, 8, 30)),
      ]);

      expect(record.ultimoIntentoPara(const []), record.eventos.last);
      expect(
        record.ultimoIntentoPara([Evento.desayuno])?.status,
        ScanStatus.denied,
      );
      expect(record.ultimoIntentoPara([Evento.comida]), isNull);
    });
  });

  group('ScanStatus', () {
    test('tiene exactamente los cuatro estados esperados', () {
      expect(
        ScanStatus.values,
        equals([
          ScanStatus.reserved,
          ScanStatus.notReserved,
          ScanStatus.inactive,
          ScanStatus.denied,
        ]),
      );
    });
  });

  group('ScanType', () {
    test('tiene exactamente los dos tipos esperados', () {
      expect(
        ScanType.values,
        equals([ScanType.solapine, ScanType.tarjeta]),
      );
    });
  });

  group('EventoScan', () {
    test('serializa y deserializa con y sin puerta', () {
      final now = DateTime.now();
      final conPuerta = EventoScan(
        evento: Evento.almuerzo,
        timestamp: now,
        puerta: '111',
      );

      final json = conPuerta.toJson();
      final deserialized = EventoScan.fromJson(json);

      expect(deserialized.evento, equals(conPuerta.evento));
      expect(deserialized.timestamp, equals(conPuerta.timestamp));
      expect(deserialized.puerta, equals(conPuerta.puerta));

      final sinPuerta = EventoScan(
        evento: Evento.desayuno,
        timestamp: now,
      );

      expect(
        EventoScan.fromJson(sinPuerta.toJson()).puerta,
        isNull,
      );
    });

    test('el origen viaja en el JSON y por defecto es local', () {
      final importado = EventoScan(
        evento: Evento.almuerzo,
        timestamp: DateTime(2026, 10, 9, 12),
        origen: OrigenScan.importado,
      );

      expect(
        EventoScan.fromJson(importado.toJson()).origen,
        OrigenScan.importado,
      );

      // Dato viejo sin el campo: era un escaneo local.
      final jsonViejo = importado.toJson()..remove('origen');
      expect(EventoScan.fromJson(jsonViejo).origen, OrigenScan.local);
    });

    test('el canal y el motivo viajan en el JSON con sus defaults', () {
      final manual = EventoScan(
        evento: Evento.almuerzo,
        timestamp: DateTime(2026, 10, 9, 12),
        canal: CanalIngreso.manual,
        motivo: 'Solapín no legible',
      );

      final restaurado = EventoScan.fromJson(manual.toJson());

      expect(restaurado.canal, CanalIngreso.manual);
      expect(restaurado.motivo, 'Solapín no legible');

      // Dato viejo sin los campos: entró por cámara y no tiene motivo.
      final jsonViejo = manual.toJson()
        ..remove('canal')
        ..remove('motivo');
      final viejo = EventoScan.fromJson(jsonViejo);

      expect(viejo.canal, CanalIngreso.escaneado);
      expect(viejo.motivo, isNull);
    });
  });

  group('ScanRecord - tipos de denegado', () {
    ScanRecord conEventos(List<EventoScan> eventos) => ScanRecord(
          id: 'id-1',
          code: 'ABC123',
          type: ScanType.solapine,
          scannedAt: eventos.first.timestamp,
          eventos: eventos,
          status: eventos.last.status,
        );

    EventoScan intento(
      Evento evento,
      DateTime timestamp, {
      String? puerta,
      ScanStatus status = ScanStatus.reserved,
    }) =>
        EventoScan(
            evento: evento,
            timestamp: timestamp,
            puerta: puerta,
            status: status);

    test('misma puerta dos veces → múltiple', () {
      final r = conEventos([
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8), puerta: '121'),
        intento(Evento.desayuno, DateTime(2026, 10, 9, 9),
            puerta: '121', status: ScanStatus.denied),
      ]);

      expect(r.tiposDenegadoEnDia(r.eventos.last), {TipoDenegado.multiple});
    });

    test('dos puertas distintas → cruzado', () {
      final r = conEventos([
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8), puerta: '121'),
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8, 30),
            puerta: '131', status: ScanStatus.denied),
      ]);

      expect(r.tiposDenegadoEnDia(r.eventos.last), {TipoDenegado.cruzado});
    });

    test('repetida más otra puerta → múltiple y cruzado', () {
      final r = conEventos([
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8), puerta: '121'),
        intento(Evento.desayuno, DateTime(2026, 10, 9, 9),
            puerta: '121', status: ScanStatus.denied),
        intento(Evento.desayuno, DateTime(2026, 10, 9, 10),
            puerta: '131', status: ScanStatus.denied),
      ]);

      expect(r.tiposDenegadoEnDia(r.eventos.last),
          {TipoDenegado.multiple, TipoDenegado.cruzado});
    });

    test('un solo intento no tiene tipo', () {
      final r = conEventos([
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8), puerta: '121'),
      ]);

      expect(r.tiposDenegadoEnDia(r.eventos.single), isEmpty);
    });

    test('otros días u otros eventos no cuentan', () {
      final r = conEventos([
        intento(Evento.desayuno, DateTime(2026, 10, 8, 8), puerta: '121'),
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8), puerta: '131'),
        intento(Evento.almuerzo, DateTime(2026, 10, 9, 12), puerta: '121'),
      ]);

      expect(r.tiposDenegadoEnDia(r.eventos[1]), isEmpty);
    });

    test('repetida sin dato de puerta cuenta como múltiple', () {
      final r = conEventos([
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8)),
        intento(Evento.desayuno, DateTime(2026, 10, 9, 9),
            status: ScanStatus.denied),
      ]);

      expect(r.tiposDenegadoEnDia(r.eventos.last), {TipoDenegado.multiple});
    });

    test('una sin puerta y otra con puerta no inventa cruzado', () {
      final r = conEventos([
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8)),
        intento(Evento.desayuno, DateTime(2026, 10, 9, 9),
            puerta: '131', status: ScanStatus.denied),
      ]);

      expect(r.tiposDenegadoEnDia(r.eventos.last), isEmpty);
    });
  });
}