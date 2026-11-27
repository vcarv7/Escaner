import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/data/services/excel_import_service.dart';
import 'package:escaner_1/data/services/import_merge_service.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/persona.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';

void main() {
  FilaImportada fila(
    String credencial,
    Evento evento,
    DateTime timestamp, {
    String puerta = '132',
    String nombre = 'Juan Perez',
    String area = 'Facultad',
    CanalIngreso canal = CanalIngreso.escaneado,
    ScanType tipoCredencial = ScanType.solapine,
    String? tipoTarjeta,
  }) {
    return FilaImportada(
      credencial: credencial,
      nombre: nombre,
      area: area,
      evento: evento,
      timestamp: timestamp,
      puerta: puerta,
      canal: canal,
      tipoCredencial: tipoCredencial,
      tipoTarjeta: tipoTarjeta,
    );
  }

  ScanRecord record(
    String code,
    List<EventoScan> eventos, {
    String? area,
    ScanStatus status = ScanStatus.reserved,
  }) {
    return ScanRecord(
      id: code,
      code: code,
      type: ScanType.solapine,
      scannedAt:
          eventos.isEmpty ? DateTime(2026, 10, 9, 8) : eventos.first.timestamp,
      personaNombre: 'Local',
      personaSolapine: code,
      personaArea: area,
      eventos: eventos,
      status: status,
    );
  }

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
        status: status,
      );

  Persona? sinResolver(String codigo) => null;

  group('ImportMergeService.merge', () {
    test('un registro nuevo entra con el pase válido y los datos del archivo',
        () {
      final result = ImportMergeService.merge(
        [],
        [fila('T1', Evento.desayuno, DateTime(2026, 10, 9, 8, 0, 5))],
        (codigo) => const Persona(
          idPersona: 'p1',
          codigoSolapin: 'C1',
          solapin: 'T1',
          nombreCompleto: 'Juan Perez',
          categoriaResidente: 2,
        ),
      );

      expect(result.records, hasLength(1));
      final r = result.records.single;
      expect(r.code, 'T1');
      expect(r.personaId, 'p1');
      expect(r.personaSolapine, 'T1');
      expect(r.personaNombre, 'Juan Perez');
      expect(r.personaArea, 'Facultad');
      expect(r.categoriaResidente, 2);
      expect(r.eventos.single.status, ScanStatus.reserved);
      expect(r.eventos.single.puerta, '132');
      expect(r.status, ScanStatus.reserved);
      expect(result.resumen.accesosImportados, 1);
      expect(result.resumen.duplicadosDenegados, 0);
    });

    test('agrupa varias filas de la misma persona en un registro', () {
      final result = ImportMergeService.merge(
        [],
        [
          fila('T1', Evento.desayuno, DateTime(2026, 10, 9, 8, 0, 5)),
          fila('T1', Evento.almuerzo, DateTime(2026, 10, 9, 12, 30, 45),
              puerta: '131'),
        ],
        sinResolver,
      );

      expect(result.records, hasLength(1));
      expect(result.records.single.eventos, hasLength(2));
      expect(
        result.records.single.eventos.map((e) => e.evento),
        [Evento.desayuno, Evento.almuerzo],
      );
      expect(result.resumen.accesosImportados, 2);
    });

    test('duplicado (mismo evento y día, otra hora) queda denegado', () {
      final local = record('T1',
          [intento(Evento.desayuno, DateTime(2026, 10, 9, 8, 0), puerta: '132')]);

      final result = ImportMergeService.merge(
        [local],
        [
          fila('T1', Evento.desayuno, DateTime(2026, 10, 9, 8, 5),
              puerta: '131'),
        ],
        sinResolver,
      );

      final r = result.records.single;
      expect(r.eventos, hasLength(2));
      expect(r.eventos.first.status, ScanStatus.reserved);
      expect(r.eventos.last.status, ScanStatus.denied);
      expect(r.status, ScanStatus.denied);
      expect(result.resumen.duplicadosDenegados, 1);
      expect(result.resumen.accesosImportados, 0);
    });

    test('duplicado en la misma hora pero otra puerta también queda denegado',
        () {
      final local = record(
        'T1',
        [intento(Evento.desayuno, DateTime(2026, 10, 9, 8, 0, 5), puerta: '132')],
      );

      final result = ImportMergeService.merge(
        [local],
        [
          fila('T1', Evento.desayuno, DateTime(2026, 10, 9, 8, 0, 5),
              puerta: '131'),
        ],
        sinResolver,
      );

      expect(result.records.single.eventos.last.status, ScanStatus.denied);
      expect(result.resumen.duplicadosDenegados, 1);
    });

    test(
        'el pase importado más temprano manda: el local posterior queda denegado',
        () {
      final local = record(
        'T1',
        [intento(Evento.desayuno, DateTime(2026, 10, 9, 8, 5), puerta: '132')],
      );

      final result = ImportMergeService.merge(
        [local],
        [
          fila('T1', Evento.desayuno, DateTime(2026, 10, 9, 8, 0),
              puerta: '131'),
        ],
        sinResolver,
      );

      final r = result.records.single;
      expect(r.eventos, hasLength(2));
      expect(r.eventos.first.timestamp, DateTime(2026, 10, 9, 8, 0));
      expect(r.eventos.first.status, ScanStatus.reserved);
      expect(r.eventos.last.timestamp, DateTime(2026, 10, 9, 8, 5));
      expect(r.eventos.last.status, ScanStatus.denied);
      expect(r.status, ScanStatus.denied);
      expect(result.resumen.duplicadosDenegados, 1);
      expect(result.resumen.accesosImportados, 0);
      expect(result.resumen.huboCambios, isTrue);
    });

    test('reimportar sanea una tupla torcida (el más temprano válido)', () {
      final torcido = record('T1', [
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8, 0),
            puerta: '131', status: ScanStatus.denied),
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8, 5), puerta: '132'),
      ]);

      final result = ImportMergeService.merge(
        [torcido],
        [
          fila('T1', Evento.desayuno, DateTime(2026, 10, 9, 8, 0),
              puerta: '131'),
        ],
        sinResolver,
      );

      final r = result.records.single;
      expect(r.eventos.first.timestamp, DateTime(2026, 10, 9, 8, 0));
      expect(r.eventos.first.status, ScanStatus.reserved);
      expect(r.eventos.last.status, ScanStatus.denied);
      expect(r.status, ScanStatus.denied);
      expect(result.resumen.omitidos, 1);
      expect(result.resumen.accesosImportados, 0);
      expect(result.resumen.duplicadosDenegados, 0);
      expect(result.resumen.huboCambios, isTrue);
    });

    test('el pase idéntico (mismo evento, día, hora y puerta) se omite', () {
      final local = record(
        'T1',
        [intento(Evento.desayuno, DateTime(2026, 10, 9, 8, 0, 5), puerta: '132')],
      );

      final result = ImportMergeService.merge(
        [local],
        [fila('T1', Evento.desayuno, DateTime(2026, 10, 9, 8, 0, 5))],
        sinResolver,
      );

      expect(result.records.single.eventos, hasLength(1));
      expect(result.resumen.omitidos, 1);
      expect(result.resumen.duplicadosDenegados, 0);
      expect(result.resumen.accesosImportados, 0);
    });

    test('importar dos veces la misma lista es idempotente', () {
      final primera = ImportMergeService.merge(
        [],
        [fila('T1', Evento.desayuno, DateTime(2026, 10, 9, 8, 0, 5))],
        sinResolver,
      );
      final segunda = ImportMergeService.merge(
        primera.records,
        [fila('T1', Evento.desayuno, DateTime(2026, 10, 9, 8, 0, 5))],
        sinResolver,
      );

      expect(segunda.records.single.eventos, hasLength(1));
      expect(segunda.resumen.accesosImportados, 0);
      expect(segunda.resumen.duplicadosDenegados, 0);
      expect(segunda.resumen.omitidos, 1);
      expect(segunda.resumen.huboCambios, isFalse);
    });

    test('un día distinto no es duplicado', () {
      final local = record(
        'T1',
        [intento(Evento.desayuno, DateTime(2026, 10, 8, 8, 0), puerta: '132')],
      );

      final result = ImportMergeService.merge(
        [local],
        [fila('T1', Evento.desayuno, DateTime(2026, 10, 9, 8, 0, 5))],
        sinResolver,
      );

      expect(result.records.single.eventos, hasLength(2));
      expect(result.records.single.eventos.last.status, ScanStatus.reserved);
      expect(result.resumen.accesosImportados, 1);
    });

    test('dentro del mismo archivo el repetido también queda denegado', () {
      final result = ImportMergeService.merge(
        [],
        [
          fila('T1', Evento.desayuno, DateTime(2026, 10, 9, 8, 0, 5)),
          fila('T1', Evento.desayuno, DateTime(2026, 10, 9, 8, 7, 10),
              puerta: '131'),
        ],
        sinResolver,
      );

      final r = result.records.single;
      expect(
        r.eventos.map((e) => e.status),
        [ScanStatus.reserved, ScanStatus.denied],
      );
      expect(result.resumen.accesosImportados, 1);
      expect(result.resumen.duplicadosDenegados, 1);
    });

    test('rellena el área de un registro existente que no la tenía', () {
      final local = record(
        'T1',
        [intento(Evento.almuerzo, DateTime(2026, 10, 9, 12, 0), puerta: '132')],
      );

      final result = ImportMergeService.merge(
        [local],
        [
          fila('T1', Evento.desayuno, DateTime(2026, 10, 9, 8, 0, 5),
              area: 'Dirección de Gestión'),
        ],
        sinResolver,
      );

      expect(result.records.single.personaArea, 'Dirección de Gestión');
    });

    test('el catálogo no resuelve: el registro igual entra, sin personaId', () {
      final result = ImportMergeService.merge(
        [],
        [fila('T9', Evento.desayuno, DateTime(2026, 10, 9, 8, 0, 5))],
        sinResolver,
      );

      final r = result.records.single;
      expect(r.personaId, isNull);
      // Sin catálogo no se sabe la residencia: el backend cuenta la
      // desconocida como externa, así que no se inventa un 1 (interno).
      expect(r.categoriaResidente, isNull);
      expect(r.personaSolapine, 'T9');
    });

    test('el resumen cuenta tuplas múltiples y cruzadas', () {
      final result = ImportMergeService.merge(
        [],
        [
          // Múltiple: misma puerta dos veces.
          fila('T1', Evento.desayuno, DateTime(2026, 10, 9, 8, 0, 5),
              puerta: '121'),
          fila('T1', Evento.desayuno, DateTime(2026, 10, 9, 8, 5, 0),
              puerta: '121'),
          // Cruzada: dos puertas distintas.
          fila('T2', Evento.desayuno, DateTime(2026, 10, 9, 8, 0, 5),
              puerta: '121'),
          fila('T2', Evento.desayuno, DateTime(2026, 10, 9, 8, 30, 0),
              puerta: '131'),
          // Válida: una sola fila.
          fila('T3', Evento.desayuno, DateTime(2026, 10, 9, 8, 0, 5),
              puerta: '121'),
        ],
        sinResolver,
      );

      expect(result.resumen.multiples, 1);
      expect(result.resumen.cruzados, 1);
    });

    test('una tupla con ambos tipos suma en los dos contadores', () {
      final result = ImportMergeService.merge(
        [],
        [
          fila('T1', Evento.desayuno, DateTime(2026, 10, 9, 8, 0, 5),
              puerta: '121'),
          fila('T1', Evento.desayuno, DateTime(2026, 10, 9, 8, 5, 0),
              puerta: '121'),
          fila('T1', Evento.desayuno, DateTime(2026, 10, 9, 8, 9, 0),
              puerta: '131'),
        ],
        sinResolver,
      );

      expect(result.resumen.multiples, 1);
      expect(result.resumen.cruzados, 1);
    });

    test('sin tuplas denegadas no hay conteo por tipo', () {
      final result = ImportMergeService.merge(
        [],
        [fila('T1', Evento.desayuno, DateTime(2026, 10, 9, 8, 0, 5))],
        sinResolver,
      );

      expect(result.resumen.multiples, 0);
      expect(result.resumen.cruzados, 0);
    });

    test('los intentos importados quedan marcados como importados', () {
      final local = record(
        'T1',
        [intento(Evento.desayuno, DateTime(2026, 10, 9, 8), puerta: '121')],
      );

      final result = ImportMergeService.merge(
        [local],
        [
          fila('T1', Evento.desayuno, DateTime(2026, 10, 9, 8, 30),
              puerta: '131'),
        ],
        sinResolver,
      );

      final eventos = result.records.single.eventos;
      expect(eventos.first.origen, OrigenScan.local);
      expect(eventos.last.origen, OrigenScan.importado);
    });

    test('el intento importado conserva el canal de ingreso del archivo', () {
      final result = ImportMergeService.merge(
        [],
        [
          fila('T1', Evento.desayuno, DateTime(2026, 10, 9, 8, 0, 5),
              canal: CanalIngreso.manual),
        ],
        sinResolver,
      );

      final intento = result.records.single.eventos.single;
      expect(intento.canal, CanalIngreso.manual);
      expect(intento.origen, OrigenScan.importado);
    });

    test('la canonización no borra el canal del intento', () {
      final result = ImportMergeService.merge(
        [],
        [
          fila('T1', Evento.desayuno, DateTime(2026, 10, 9, 8, 0, 5),
              canal: CanalIngreso.manual),
          fila('T1', Evento.desayuno, DateTime(2026, 10, 9, 8, 30, 5),
              puerta: '131'),
        ],
        sinResolver,
      );

      final eventos = result.records.single.eventos;
      // El más temprano queda válido y el otro denegado, pero el canal de cada
      // uno se mantiene: un torpedo no vuelve a ser escaneado.
      expect(eventos.first.status, ScanStatus.reserved);
      expect(eventos.first.canal, CanalIngreso.manual);
      expect(eventos.last.status, ScanStatus.denied);
      expect(eventos.last.canal, CanalIngreso.escaneado);
    });

    test('rellena el CI que le falta a un registro ya importado', () {
      // El registro se escaneó antes de que la app guardara el CI: de sus
      // primeros 6 dígitos sale la edad que muestra la card.
      final existente = record('T1', [
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8, 0, 5), puerta: '132'),
      ]);

      final result = ImportMergeService.merge(
        [existente],
        [fila('T1', Evento.desayuno, DateTime(2026, 10, 9, 8, 0, 5))],
        (codigo) => const Persona(
          idPersona: 'p1',
          codigoSolapin: 'C1',
          solapin: 'T1',
          nombreCompleto: 'Juan Perez',
          ci: '010426789',
        ),
      );

      expect(result.records.single.personaCi, '010426789');
    });

    test('no pisa el CI que el registro ya traía', () {
      final conCi = record('T1', [
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8, 0, 5), puerta: '132'),
      ]).copyWith(personaCi: '999999999');

      final result = ImportMergeService.merge(
        [conCi],
        [fila('T1', Evento.desayuno, DateTime(2026, 10, 9, 8, 0, 5))],
        (codigo) => const Persona(
          idPersona: 'p1',
          codigoSolapin: 'C1',
          solapin: 'T1',
          nombreCompleto: 'Juan Perez',
          ci: '010426789',
        ),
      );

      expect(result.records.single.personaCi, '999999999');
    });
  });

  group('ImportMergeService tipo de credencial', () {
    test('un archivo de tarjeta crea la tarjeta con su tipo', () {
      final result = ImportMergeService.merge(
        [],
        [
          fila(
            'TAE0DDBJX20',
            Evento.desayuno,
            DateTime(2026, 10, 9, 8, 0, 5),
            tipoCredencial: ScanType.tarjeta,
            tipoTarjeta: 'Nuevo Ingreso',
          ),
        ],
        sinResolver,
      );

      final creada = result.records.single;
      expect(creada.type, ScanType.tarjeta);
      expect(creada.tarjetaTipo, 'Nuevo Ingreso');
      expect(creada.code, 'TAE0DDBJX20');
      expect(creada.personaSolapine, 'TAE0DDBJX20');
    });

    test('la credencial de la tarjeta manda aunque el catálogo resuelva', () {
      final result = ImportMergeService.merge(
        [],
        [
          fila(
            'TAE0DDBJX20',
            Evento.desayuno,
            DateTime(2026, 10, 9, 8, 0, 5),
            tipoCredencial: ScanType.tarjeta,
            tipoTarjeta: 'Familiar',
          ),
        ],
        (codigo) => const Persona(
          idPersona: 'p1',
          codigoSolapin: 'C1',
          solapin: 'S1',
          nombreCompleto: 'Juan Perez',
        ),
      );

      expect(result.records.single.type, ScanType.tarjeta);
      expect(result.records.single.personaSolapine, 'TAE0DDBJX20');
    });

    test('un solapín existente no se convierte en tarjeta', () {
      final local = record('T1', [
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8, 0, 5), puerta: '132'),
      ]);

      final result = ImportMergeService.merge(
        [local],
        [
          fila(
            'T1',
            Evento.almuerzo,
            DateTime(2026, 10, 9, 12, 0, 5),
            tipoCredencial: ScanType.tarjeta,
            tipoTarjeta: 'Nuevo Ingreso',
          ),
        ],
        sinResolver,
      );

      expect(result.records.single.type, ScanType.solapine);
      expect(result.records.single.tarjetaTipo, isNull);
      expect(result.records.single.eventos, hasLength(2));
    });

    test('una tarjeta existente no se degrada a solapín', () {
      final local = record('T1', [
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8, 0, 5), puerta: '132'),
      ]).copyWith(type: ScanType.tarjeta, tarjetaTipo: 'Familiar');

      final result = ImportMergeService.merge(
        [local],
        [
          fila(
            'T1',
            Evento.almuerzo,
            DateTime(2026, 10, 9, 12, 0, 5),
          ),
        ],
        sinResolver,
      );

      expect(result.records.single.type, ScanType.tarjeta);
      expect(result.records.single.tarjetaTipo, 'Familiar');
      expect(result.records.single.eventos, hasLength(2));
    });
  });
}
