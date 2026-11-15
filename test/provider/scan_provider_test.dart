import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/persona.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';
import 'package:escaner_1/data/services/excel_import_service.dart';
import 'package:escaner_1/presentation/providers/persona_provider.dart';
import 'package:escaner_1/presentation/providers/scan_provider.dart';

import 'persona_provider_test.mocks.dart';

void main() {
  late PersonaProvider personaProvider;
  late ScanProvider scanProvider;
  late DateTime hoy;

  setUp(() async {
    final mockRepository = MockPersonaRepository();
    final mockCacheService = MockPersonaCacheService();
    personaProvider = PersonaProvider(
      repository: mockRepository,
      cacheService: mockCacheService,
    );
    when(mockRepository.getAllPersonas()).thenAnswer((_) async => const [
          Persona(idPersona: '1', codigoSolapin: 'ABC001', solapin: '001',
              nombreCompleto: 'Juan Perez', area: 'Dirección de Prueba'),
        ]);
    when(mockRepository.hasCache()).thenAnswer((_) async => true);
    when(mockCacheService.loadMeta()).thenAnswer((_) async => null);
    await personaProvider.loadFromCache();

    scanProvider = ScanProvider();
    hoy = DateTime.now();
  });

  tearDown(() {
    personaProvider.dispose();
    scanProvider.dispose();
  });

  ScanRecord? recordDe(String code) {
    final matches = scanProvider.records
        .where((r) => r.code.toUpperCase() == code.toUpperCase())
        .toList();
    return matches.isEmpty ? null : matches.last;
  }

  group('processScan - caso C (código nuevo)', () {
    test('resuelve contra el catálogo local y queda reserved', () {
      final outcome = scanProvider.processScan(
          'ABC001', Evento.desayuno, '1', personaProvider);

      expect(outcome, ScanOutcome.registrado);
      final record = recordDe('ABC001');
      expect(record, isNotNull);
      expect(record!.status, ScanStatus.reserved);
      expect(record.personaNombre, 'Juan Perez');
      expect(record.personaArea, 'Dirección de Prueba');
      expect(record.eventos.single.evento, Evento.desayuno);
      expect(record.eventos.single.status, ScanStatus.reserved);
    });

    test('código en minúsculas se normaliza y resuelve igual', () {
      scanProvider.processScan('abc001', Evento.desayuno, null, personaProvider);

      final record = recordDe('ABC001');
      expect(record, isNotNull);
      expect(record!.code, 'ABC001');
      expect(record.status, ScanStatus.reserved);
    });

    test('código desconocido solo avisa: no registra nada', () {
      final outcome = scanProvider.processScan(
          'XYZ999', Evento.almuerzo, null, personaProvider);

      expect(outcome, ScanOutcome.inactivo);
      expect(scanProvider.records, isEmpty);
    });

    test('código inválido (símbolos) no registra nada', () {
      final outcome = scanProvider.processScan(
          '!!!!!', Evento.desayuno, null, personaProvider);

      expect(outcome, ScanOutcome.invalido);
      expect(scanProvider.records, isEmpty);
    });

    test('la credencial guardada es el solapín público, no el código de barras',
        () {
      scanProvider.processScan('ABC001', Evento.desayuno, '1', personaProvider);

      final record = recordDe('ABC001')!;
      // 'ABC001' es el codigoSolapin (privado) y '001' el solapín público.
      expect(record.code, 'ABC001');
      expect(record.personaSolapine, '001');
      expect(record.credencialVisible, '001');
    });
  });

  group('processScan - caso A (duplicado mismo evento y día)', () {
    test('queda denied para ese evento y el registro global refleja denied', () {
      scanProvider.processScan('ABC001', Evento.desayuno, '1', personaProvider);
      final outcome = scanProvider.processScan(
          'ABC001', Evento.desayuno, '1', personaProvider);

      expect(outcome, ScanOutcome.duplicado);
      final record = recordDe('ABC001')!;
      expect(record.status, ScanStatus.denied);
      expect(record.eventos.length, 2);
      expect(record.eventos.last.status, ScanStatus.denied);
      expect(record.eventos.first.status, ScanStatus.reserved);
    });

    test('un escaneo a medianoche exacta cuenta para el dedup del día', () {
      final medianoche = DateTime(2026, 10, 9);
      scanProvider.processScan('ABC001', Evento.desayuno, '1', personaProvider,
          timestamp: medianoche);
      final outcome = scanProvider.processScan(
          'ABC001', Evento.desayuno, '1', personaProvider,
          timestamp: medianoche.add(const Duration(hours: 8)));

      expect(outcome, ScanOutcome.duplicado);
    });
  });

  group('processScan - caso B (otro evento o día)', () {
    test('otro evento el mismo día pasa y desmarca el registro', () {
      scanProvider.processScan('ABC001', Evento.desayuno, '1', personaProvider);
      scanProvider.processScan('ABC001', Evento.desayuno, '1', personaProvider);
      final outcome = scanProvider.processScan(
          'ABC001', Evento.almuerzo, '1', personaProvider);

      expect(outcome, ScanOutcome.registrado);
      final record = recordDe('ABC001')!;
      expect(record.status, ScanStatus.reserved);
      expect(record.eventos.map((e) => e.evento),
          orderedEquals([Evento.desayuno, Evento.desayuno, Evento.almuerzo]));
      expect(record.eventos.map((e) => e.status),
          orderedEquals([ScanStatus.reserved, ScanStatus.denied, ScanStatus.reserved]));
    });

    test('un desconocido no toca un registro existente', () {
      scanProvider.processScan('ABC001', Evento.desayuno, null, personaProvider);
      final outcome = scanProvider.processScan(
          'XYZ999', Evento.comida, null, personaProvider);

      expect(outcome, ScanOutcome.inactivo);
      expect(scanProvider.records, hasLength(1));
      expect(recordDe('XYZ999'), isNull);
      expect(recordDe('ABC001')!.eventos, hasLength(1));
    });

    test('el mismo evento al día siguiente vuelve a pasar (dedup es por día)', () {
      scanProvider.processScan('ABC001', Evento.desayuno, '1', personaProvider);
      // Día calendario siguiente (mediodía), no +24 h: en el cambio de horario
      // de verano +24 h puede caer en el mismo día.
      final manana = DateTime(hoy.year, hoy.month, hoy.day + 1, 12);
      final outcome = scanProvider.processScan(
          'ABC001', Evento.desayuno, '1', personaProvider, timestamp: manana);

      expect(outcome, ScanOutcome.registrado);
      final record = recordDe('ABC001')!;
      expect(record.status, ScanStatus.reserved);
      expect(record.eventos.map((e) => e.status),
          orderedEquals([ScanStatus.reserved, ScanStatus.reserved]));
    });
  });

  group('persistencia del status por EventoScan', () {
    test('fromJson sin status migra a reserved', () {
      final eventoScan = EventoScan.fromJson({
        'evento': 'almuerzo',
        'timestamp': DateTime(2026, 9, 29, 12, 30).toIso8601String(),
        'puerta': '1',
      });

      expect(eventoScan.status, ScanStatus.reserved);
    });

    test('fromJson respeta el status guardado', () {
      final eventoScan = EventoScan.fromJson({
        'evento': 'desayuno',
        'timestamp': DateTime(2026, 9, 29, 8, 0).toIso8601String(),
        'puerta': null,
        'status': 'denied',
      });

      expect(eventoScan.status, ScanStatus.denied);
    });

    test('round-trip del registro conserva status de eventos', () {
      final record = ScanRecord(
        id: 'id-1',
        code: 'ABC001',
        type: ScanType.solapine,
        scannedAt: DateTime(2026, 9, 29, 8, 0),
        personaId: '1',
        personaSolapine: '001',
        personaNombre: 'Juan Perez',
        eventos: [
          EventoScan(
            evento: Evento.desayuno,
            timestamp: DateTime(2026, 9, 29, 8, 0),
            status: ScanStatus.reserved,
          ),
        ],
        status: ScanStatus.denied,
      );

      final restored = ScanRecord.fromJson(record.toJson());

      expect(restored.status, ScanStatus.denied);
      expect(restored.eventos.single.status, ScanStatus.reserved);
    });
  });

  group('processScan - ingreso manual (permitirDesconocido)', () {
    test('un código fuera del catálogo se registra con solo el solapín', () {
      final outcome = scanProvider.processScan(
        'T99999',
        Evento.desayuno,
        '121',
        personaProvider,
        permitirDesconocido: true,
        manual: true,
      );

      expect(outcome, ScanOutcome.registrado);
      final record = scanProvider.records.single;
      expect(record.code, 'T99999');
      expect(record.sinPersona, isTrue);
      // El número escrito es el solapín: el diálogo pide "el número de
      // solapín", así que es público.
      expect(record.personaSolapine, 'T99999');
      expect(record.personaNombre, isNull);
      expect(record.status, ScanStatus.reserved);
    });

    test('por cámara el desconocido no guarda el código de barras', () {
      final outcome = scanProvider.processScan(
        'T99999',
        Evento.desayuno,
        '121',
        personaProvider,
        permitirDesconocido: true,
      );

      expect(outcome, ScanOutcome.registrado);
      final record = scanProvider.records.single;
      // El código escaneado es el código de barras privado: no se guarda
      // como credencial ni se muestra.
      expect(record.personaSolapine, isNull);
      expect(record.credencialVisible, isNull);
    });

    test('por cámara (sin el flag) el desconocido sigue siendo inactivo', () {
      final outcome = scanProvider.processScan(
          'T99999', Evento.desayuno, '121', personaProvider);

      expect(outcome, ScanOutcome.inactivo);
      expect(scanProvider.records, isEmpty);
    });

    test('el duplicado del mismo evento y día queda denegado', () {
      scanProvider.processScan(
          'T99999', Evento.desayuno, '121', personaProvider,
          permitirDesconocido: true);
      final outcome = scanProvider.processScan(
          'T99999', Evento.desayuno, '121', personaProvider,
          permitirDesconocido: true);

      expect(outcome, ScanOutcome.duplicado);
      final record = scanProvider.records.single;
      expect(record.status, ScanStatus.denied);
      expect(record.eventos, hasLength(2));
      expect(record.eventos.last.status, ScanStatus.denied);
    });
  });

  group('processScan - canal de ingreso (torpedo)', () {
    test('por cámara el intento queda escaneado', () {
      scanProvider.processScan(
          'ABC001', Evento.desayuno, '121', personaProvider);

      expect(recordDe('ABC001')!.eventos.single.canal, CanalIngreso.escaneado);
    });

    test('por el FAB el intento queda manual', () {
      final outcome = scanProvider.processScan(
          'ABC001', Evento.desayuno, '121', personaProvider,
          permitirDesconocido: true, manual: true);

      expect(outcome, ScanOutcome.registrado);
      expect(recordDe('ABC001')!.eventos.single.canal, CanalIngreso.manual);
    });

    test('un manual del mismo evento y día tras el escaneo queda duplicado', () {
      scanProvider.processScan(
          'ABC001', Evento.desayuno, '121', personaProvider);
      final outcome = scanProvider.processScan(
          'ABC001', Evento.desayuno, '121', personaProvider,
          permitirDesconocido: true, manual: true);

      // Ya cogió la comida de ese evento/día: no se vuelve a conceder.
      expect(outcome, ScanOutcome.duplicado);
      final record = recordDe('ABC001')!;
      expect(record.status, ScanStatus.denied);
      expect(record.eventos, hasLength(2));
      expect(record.eventos.last.status, ScanStatus.denied);
      // El intento rechazado conserva que fue por el FAB.
      expect(record.eventos.last.canal, CanalIngreso.manual);
    });

    test('el escaneo posterior a un torpedo también queda duplicado', () {
      scanProvider.processScan(
          'ABC001', Evento.desayuno, '121', personaProvider,
          permitirDesconocido: true, manual: true);
      final outcome = scanProvider.processScan(
          'ABC001', Evento.desayuno, '121', personaProvider);

      expect(outcome, ScanOutcome.duplicado);
      expect(recordDe('ABC001')!.eventos.last.canal, CanalIngreso.escaneado);
    });

    test('el motivo se guarda solo en el ingreso manual', () {
      scanProvider.processScan('ABC001', Evento.desayuno, '121',
          personaProvider,
          permitirDesconocido: true, manual: true,
          motivo: 'No base de datos');

      expect(recordDe('ABC001')!.eventos.single.motivo, 'No base de datos');
    });

    test('un escaneo por cámara ignora el motivo aunque se pase', () {
      scanProvider.processScan('ABC001', Evento.desayuno, '121',
          personaProvider,
          motivo: 'Autorizo');

      // El motivo es del torpedo: un escaneo normal no lo lleva.
      expect(recordDe('ABC001')!.eventos.single.motivo, isNull);
    });
  });

  group('applyImport', () {
    test('unifica por solapín y deja el duplicado como denegado', () {
      scanProvider.processScan('ABC001', Evento.desayuno, '132', personaProvider,
          timestamp: DateTime(2026, 10, 9, 8, 0, 5));

      final resumen = scanProvider.applyImport(
        [
          FilaImportada(
            credencial: '001',
            nombre: 'Juan Perez',
            area: 'Facultad',
            evento: Evento.desayuno,
            timestamp: DateTime(2026, 10, 9, 8, 5),
            puerta: '131',
          ),
        ],
        personaProvider.findPersona,
      );

      expect(resumen.duplicadosDenegados, 1);
      expect(scanProvider.records, hasLength(1));
      final record = scanProvider.records.single;
      expect(record.code, 'ABC001');
      expect(
        record.eventos.map((e) => e.status),
        [ScanStatus.reserved, ScanStatus.denied],
      );
    });

    test('una persona fuera del catálogo igual entra con los datos del archivo',
        () {
      final resumen = scanProvider.applyImport(
        [
          FilaImportada(
            credencial: 'T9',
            nombre: 'Ana',
            area: '',
            evento: Evento.almuerzo,
            timestamp: DateTime(2026, 10, 9, 12, 0),
            puerta: '121',
          ),
        ],
        personaProvider.findPersona,
      );

      expect(resumen.accesosImportados, 1);
      final record = scanProvider.records.single;
      expect(record.code, 'T9');
      expect(record.personaId, isNull);
    });

    test('el import guarda el solapín público del catálogo, no el del archivo',
        () {
      scanProvider.applyImport(
        [
          FilaImportada(
            credencial: 'ABC001',
            nombre: 'Juan Perez',
            area: 'Facultad',
            evento: Evento.almuerzo,
            timestamp: DateTime(2026, 10, 9, 12, 0),
            puerta: '121',
          ),
        ],
        personaProvider.findPersona,
      );

      final record = scanProvider.records.single;
      // El archivo trajo el código de barras; lo que se muestra y se exporta
      // es el solapín.
      expect(record.personaSolapine, '001');
      expect(record.credencialVisible, '001');
    });

    test('el escaneo del código de barras tras el import no duplica la tarjeta',
        () {
      scanProvider.applyImport(
        [
          FilaImportada(
            credencial: '001',
            nombre: 'Juan Perez',
            area: 'Facultad',
            evento: Evento.almuerzo,
            timestamp: DateTime(2026, 10, 9, 12, 0),
            puerta: '121',
          ),
        ],
        personaProvider.findPersona,
      );

      final outcome = scanProvider.processScan(
        'ABC001',
        Evento.almuerzo,
        '121',
        personaProvider,
        timestamp: DateTime(2026, 10, 9, 12, 30),
      );

      // Misma persona: el import trae el solapín público y el escaneo el
      // código de barras. Una sola tarjeta, con el acceso denegado.
      expect(outcome, ScanOutcome.duplicado);
      expect(scanProvider.records, hasLength(1));
      final record = scanProvider.records.single;
      expect(record.credencialVisible, '001');
      expect(record.eventos, hasLength(2));
    });
  });

  group('pasesValidosLocales - lo que consume el plan', () {
    test('cuenta un pase válido local por persona, evento y día', () {
      scanProvider.processScan('ABC001', Evento.desayuno, '1', personaProvider);

      expect(scanProvider.pasesValidosLocales(Evento.desayuno, hoy), 1);
      expect(scanProvider.pasesValidosLocales(Evento.almuerzo, hoy), 0);
      expect(
        scanProvider.pasesValidosLocales(
            Evento.desayuno, hoy.subtract(const Duration(days: 1))),
        0,
      );
    });

    test('el duplicado denegado no suma y los importados tampoco', () {
      scanProvider.processScan('ABC001', Evento.desayuno, '1', personaProvider);
      scanProvider.processScan('ABC001', Evento.desayuno, '2', personaProvider);
      expect(scanProvider.pasesValidosLocales(Evento.desayuno, hoy), 1);

      // Importado de otro evento el mismo día: suma a Reporte, no al plan.
      scanProvider.applyImport(
        [
          FilaImportada(
            credencial: 'ABC001',
            nombre: 'Juan Perez',
            area: '',
            evento: Evento.almuerzo,
            timestamp: hoy,
            puerta: '3',
          ),
        ],
        personaProvider.findPersona,
      );

      expect(scanProvider.pasesValidosLocales(Evento.almuerzo, hoy), 0);
      expect(scanProvider.pasesValidosLocales(Evento.desayuno, hoy), 1);
    });
  });
}
