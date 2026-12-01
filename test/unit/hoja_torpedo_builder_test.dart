import 'package:flutter_test/flutter_test.dart';

import 'package:escaner_1/core/utils/export_filename_utils.dart';
import 'package:escaner_1/data/services/hoja_torpedo_builder.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/hoja_torpedo.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';

void main() {
  final fecha = DateTime(2026, 11, 9);

  EventoScan intento({
    Evento evento = Evento.desayuno,
    DateTime? timestamp,
    String? puerta = '121',
    ScanStatus status = ScanStatus.reserved,
    CanalIngreso canal = CanalIngreso.escaneado,
    String? motivo,
  }) => EventoScan(
    evento: evento,
    timestamp: timestamp ?? DateTime(2026, 11, 9, 8, 0),
    puerta: puerta,
    status: status,
    canal: canal,
    motivo: motivo,
  );

  ScanRecord record({
    required String id,
    String? personaId = 'p1',
    String? nombre = 'Ana Pérez',
    String? solapin = 'S1',
    String? ci,
    int? residente,
    required List<EventoScan> eventos,
  }) => ScanRecord(
    id: id,
    code: 'CODIGO-$id',
    type: ScanType.solapine,
    scannedAt: DateTime(2026, 11, 9, 7, 59),
    personaId: personaId,
    personaNombre: nombre,
    personaSolapine: solapin,
    personaArea: 'Docencia',
    personaCi: ci,
    categoriaResidente: residente,
    eventos: eventos,
    status: ScanStatus.reserved,
  );

  group('clasificar: 13 categorías del nomenclador → 6 columnas', () {
    TipoCategoria clasificar({
      String? nombre,
      int? residente,
      String? ci,
    }) => HojaTorpedoBuilder.clasificar(
      categoriaNombre: nombre,
      categoriaResidente: residente,
      ci: ci,
      fecha: fecha,
    );

    test('visitante va a Vis aunque sea interno', () {
      expect(clasificar(nombre: 'visitante', residente: 1), TipoCategoria.visitante);
      expect(clasificar(nombre: 'Visitante', residente: 2), TipoCategoria.visitante);
    });

    test('estudiante va a Est', () {
      expect(clasificar(nombre: 'estudiante'), TipoCategoria.estudiante);
      expect(clasificar(nombre: 'Estudiante', residente: 1), TipoCategoria.estudiante);
    });

    test('familiar menor de 18 va a Niñ', () {
      expect(
        clasificar(nombre: 'familiar', ci: '15022661234'),
        TipoCategoria.nino,
      );
    });

    test('familiar adulto o sin CI va a Fam', () {
      expect(
        clasificar(nombre: 'familiar', ci: '01042661234'),
        TipoCategoria.familiar,
      );
      expect(clasificar(nombre: 'familiar'), TipoCategoria.familiar);
      expect(clasificar(nombre: 'familiar', ci: 'no-es-un-ci'), TipoCategoria.familiar);
    });

    test('el resto es trabajador por residencia', () {
      for (final nombre in [
        'torpedo',
        'directivo',
        'evaluador',
        'eventual',
        'profesor',
        'extranjero',
        'postgrado',
        'tercerizado',
        'trabajador',
        'servicios',
      ]) {
        expect(
          clasificar(nombre: nombre, residente: 1),
          TipoCategoria.trabajadorInterno,
          reason: '$nombre interno',
        );
        expect(
          clasificar(nombre: nombre, residente: 2),
          TipoCategoria.trabajadorExterno,
          reason: '$nombre externo',
        );
      }
    });

    test('residencia desconocida cuenta como externa', () {
      expect(
        clasificar(nombre: 'trabajador'),
        TipoCategoria.trabajadorExterno,
      );
      expect(clasificar(nombre: null), TipoCategoria.trabajadorExterno);
    });
  });

  group('build: solo accesos reales, uno por persona/evento/día', () {
    List<HojaTorpedo> build(
      List<ScanRecord> records, {
      String? Function(String?)? categoriaNombreDe,
    }) => HojaTorpedoBuilder.build(
      records: records,
      categoriaNombreDe: categoriaNombreDe ?? (_) => null,
    );

    test('los denegados no llegan a la hoja', () {
      final hojas = build([
        record(
          id: 'r1',
          eventos: [
            intento(status: ScanStatus.denied),
          ],
        ),
      ]);

      expect(hojas, isEmpty);
    });

    test('duplicado del mismo evento y día deja el primero', () {
      final hojas = build([
        record(
          id: 'r1',
          eventos: [
            intento(timestamp: DateTime(2026, 11, 9, 8, 0)),
            intento(
              timestamp: DateTime(2026, 11, 9, 8, 5),
              status: ScanStatus.denied,
            ),
          ],
        ),
        // El mismo acceso llegó en un registro distinto (importado).
        record(
          id: 'r2',
          eventos: [
            intento(timestamp: DateTime(2026, 11, 9, 8, 3)),
          ],
        ),
      ]);

      expect(hojas, hasLength(1));
      expect(hojas.single.filas, hasLength(1));
      expect(hojas.single.filas.single.nombre, 'Ana Pérez');
    });

    test('el mismo evento en días distintos son filas distintas', () {
      final hojas = build([
        record(
          id: 'r1',
          eventos: [
            intento(timestamp: DateTime(2026, 11, 9, 8, 0)),
            intento(timestamp: DateTime(2026, 11, 10, 8, 0)),
          ],
        ),
      ]);

      expect(hojas, hasLength(2));
      expect(hojas.map((h) => h.total), [1, 1]);
    });

    test('eventos distintos del mismo día son hojas distintas', () {
      final hojas = build([
        record(
          id: 'r1',
          eventos: [
            intento(evento: Evento.desayuno, timestamp: DateTime(2026, 11, 9, 8)),
            intento(evento: Evento.comida, timestamp: DateTime(2026, 11, 9, 18)),
          ],
        ),
      ]);

      expect(hojas, hasLength(2));
      expect(hojas.map((h) => h.evento), [Evento.desayuno, Evento.comida]);
    });

    test('cruzado: misma persona y evento en dos puertas deja una sola fila', () {
      // El cruzado es UN acceso: comió una vez. Se queda el primero, en la
      // puerta donde entró; la segunda puerta no genera hoja vacía.
      final hojas = build([
        record(
          id: 'r1',
          eventos: [
            intento(timestamp: DateTime(2026, 11, 9, 8, 0), puerta: '121'),
            intento(timestamp: DateTime(2026, 11, 9, 8, 2), puerta: '131'),
          ],
        ),
      ]);

      expect(hojas, hasLength(1));
      expect(hojas.single.puerta, '121');
      expect(hojas.single.total, 1);
    });

    test('la hoja sale del día/evento/puerta con complejo y comedor', () {
      final hojas = build([
        record(id: 'r1', eventos: [intento(puerta: '131')]),
      ]);

      expect(hojas.single.complejo, 'CC1');
      expect(hojas.single.comedor, 'C3');
      expect(hojas.single.fecha, DateTime(2026, 11, 9));
    });

    test('el motivo es por intento y solo del ingreso manual', () {
      final hojas = build([
        record(
          id: 'r1',
          eventos: [
            intento(
              canal: CanalIngreso.manual,
              motivo: 'Solapín no legible',
            ),
          ],
        ),
        record(
          id: 'r2',
          personaId: 'p2',
          nombre: 'Luis Gómez',
          solapin: 'S2',
          eventos: [
            intento(timestamp: DateTime(2026, 11, 9, 8, 1)),
          ],
        ),
      ]);

      expect(hojas.single.filas, hasLength(2));
      expect(hojas.single.filas.first.motivo, 'Solapín no legible');
      expect(hojas.single.filas.last.motivo, isNull);
    });

    test('la categoría sale del nomenclador por personaId', () {
      final categorias = {'p1': 'visitante', 'p2': 'familiar'};
      final hojas = build(
        [
          record(id: 'r1', eventos: [intento()]),
          record(
            id: 'r2',
            personaId: 'p2',
            nombre: 'Niño',
            solapin: 'S2',
            ci: '15022661234',
            eventos: [intento(timestamp: DateTime(2026, 11, 9, 8, 1))],
          ),
        ],
        categoriaNombreDe: (id) => categorias[id],
      );

      expect(
        hojas.single.filas.map((f) => f.categoria),
        [TipoCategoria.visitante, TipoCategoria.nino],
      );
    });

    test('el pie suma el total: ninguna fila queda sin clasificar', () {
      final hojas = build([
        record(
          id: 'r1',
          eventos: [
            intento(evento: Evento.desayuno, timestamp: DateTime(2026, 11, 9, 8)),
            intento(evento: Evento.comida, timestamp: DateTime(2026, 11, 9, 18)),
          ],
        ),
        record(
          id: 'r2',
          personaId: 'p2',
          nombre: 'Luis Gómez',
          solapin: 'S2',
          eventos: [
            intento(
              evento: Evento.desayuno,
              timestamp: DateTime(2026, 11, 9, 8, 1),
            ),
          ],
        ),
      ]);

      for (final hoja in hojas) {
        final suma = TipoCategoria.values
            .map(hoja.conteo)
            .fold<int>(0, (a, b) => a + b);
        expect(suma, hoja.total);
      }
    });

    test('un código sin catálogo muestra el solapín, nunca el código escaneado', () {
      final hojas = build([
        record(
          id: 'r1',
          personaId: null,
          nombre: null,
          solapin: 'VISIBLE-1',
          eventos: [intento()],
        ),
      ]);

      final fila = hojas.single.filas.single;
      expect(fila.nombre, 'VISIBLE-1');
      expect(fila.solapin, 'VISIBLE-1');
      expect(fila.nombre, isNot(contains('CODIGO-')));
    });
  });

  group('nombre del PDF', () {
    HojaTorpedo hoja({
      String complejo = 'CC1',
      String comedor = 'C2',
      String puerta = '121',
      Evento evento = Evento.desayuno,
      DateTime? fechaHoja,
      int filas = 1,
    }) => HojaTorpedo(
      complejo: complejo,
      comedor: comedor,
      fecha: fechaHoja ?? fecha,
      evento: evento,
      puerta: puerta,
      filas: List.generate(
        filas,
        (i) => FilaTorpedo(
          nombre: 'Persona $i',
          categoria: TipoCategoria.trabajadorInterno,
        ),
      ),
    );

    test('una hoja usa complejo, comedor, puerta, evento y fecha', () {
      expect(
        ExportFilenameUtils.nombreReportePdf([hoja()]),
        'reporte-cc1-c2-121-desayuno-2026-11-09.pdf',
      );
    });

    test('valores distintos caen a varios', () {
      expect(
        ExportFilenameUtils.nombreReportePdf([
          hoja(),
          hoja(puerta: '131', evento: Evento.comida),
        ]),
        'reporte-cc1-c2-varios-varios-2026-11-09.pdf',
      );
    });

    test('puerta sin número (dato viejo) cae a varios', () {
      expect(
        ExportFilenameUtils.nombreReportePdf([hoja(puerta: '')]),
        'reporte-cc1-c2-varios-desayuno-2026-11-09.pdf',
      );
    });
  });

  group('tarjetas de alimentación en el modelo oficial', () {
    ScanRecord tarjeta({
      String id = 't1',
      String personaId = 'p2',
      ScanStatus status = ScanStatus.reserved,
      int? residente,
    }) => ScanRecord(
      id: id,
      code: 'TAE0DDBJX20',
      type: ScanType.tarjeta,
      scannedAt: DateTime(2026, 11, 9, 8, 0),
      personaId: personaId,
      personaNombre: 'Melisa Diaz Blanco',
      personaSolapine: 'TAE0DDBJX20',
      tarjetaId: '1632',
      tarjetaEstado: 'Con Acceso',
      tarjetaTipo: 'Nuevo Ingreso',
      tarjetaVence: DateTime(2026, 10, 25),
      categoriaResidente: residente,
      eventos: [intento(status: status)],
      status: status,
    );

    // La tarjeta es un acceso que cuenta: esa comida se sirvió. Entra con el
    // nombre de la persona asignada y su número como credencial.
    test('una tarjeta genera una fila con su nombre y su número', () {
      final hojas = HojaTorpedoBuilder.build(
        records: [tarjeta()],
        categoriaNombreDe: (_) => null,
      );

      expect(hojas, hasLength(1));
      final fila = hojas.single.filas.single;
      expect(fila.nombre, 'Melisa Diaz Blanco');
      expect(fila.solapin, 'TAE0DDBJX20');
      // Sin persona en el catálogo, la residencia desconocida cuenta externa.
      expect(fila.categoria, TipoCategoria.trabajadorExterno);
      expect(hojas.single.total, 1);
    });

    test('la categoría sale del nomenclador de la persona asignada', () {
      final hojas = HojaTorpedoBuilder.build(
        records: [tarjeta()],
        categoriaNombreDe: (_) => 'estudiante',
      );

      expect(hojas.single.filas.single.categoria, TipoCategoria.estudiante);
    });

    test('mezclada con solapines imprime las dos', () {
      final hojas = HojaTorpedoBuilder.build(
        records: [
          record(
            id: 's1',
            nombre: 'Ana Pérez',
            solapin: 'S1',
            eventos: [intento()],
          ),
          tarjeta(),
        ],
        categoriaNombreDe: (_) => null,
      );

      expect(hojas, hasLength(1));
      expect(hojas.single.filas, hasLength(2));
      expect(
        hojas.single.filas.map((fila) => fila.nombre),
        containsAll(['Ana Pérez', 'Melisa Diaz Blanco']),
      );
    });

    test('una tarjeta denegada no entra: no cogió comida', () {
      final hojas = HojaTorpedoBuilder.build(
        records: [tarjeta(status: ScanStatus.denied)],
        categoriaNombreDe: (_) => null,
      );

      expect(hojas, isEmpty);
    });
  });
}
