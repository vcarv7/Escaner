import 'package:flutter_test/flutter_test.dart';

import 'package:escaner_1/data/services/excel_service.dart';
import 'package:escaner_1/data/services/filter_service.dart';
import 'package:escaner_1/data/services/hoja_torpedo_builder.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/filtro_data.dart';
import 'package:escaner_1/domain/entities/hoja_torpedo.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';

void main() {
  final dia = DateTime(2026, 10, 9);

  EventoScan intento(
    Evento evento,
    DateTime timestamp, {
    String puerta = '121',
    ScanStatus status = ScanStatus.reserved,
    CanalIngreso canal = CanalIngreso.escaneado,
  }) {
    return EventoScan(
      evento: evento,
      timestamp: timestamp,
      puerta: puerta,
      status: status,
      canal: canal,
    );
  }

  ScanRecord record(
    String code,
    List<EventoScan> eventos, {
    String nombre = 'Ana Pérez',
    String solapin = 'S1',
  }) {
    return ScanRecord(
      id: code,
      code: code,
      type: ScanType.solapine,
      scannedAt: eventos.first.timestamp,
      personaId: 'p-$code',
      personaNombre: nombre,
      personaSolapine: solapin,
      personaArea: 'Docencia',
      eventos: eventos,
      status: eventos.last.status,
    );
  }

  FiltroData filtro({
    DateTime? fecha,
    List<Evento> eventos = const [],
    List<TipoDenegado> tipos = const [],
    List<String> puertas = const [],
    List<CanalIngreso> canales = const [],
  }) {
    return FiltroData(
      fecha: fecha ?? dia,
      eventos: eventos,
      tiposDenegados: tipos,
      puertas: puertas,
      canales: canales,
    );
  }

  List<List<String>> filasDe(List<ScanRecord> records, FiltroData f) {
    return ExcelService.buildRows(
      FilterService.proyectarIntentos(
        records,
        f,
        f.tiposDenegados.isEmpty
            ? ProyeccionExport.listaCompleta
            : ProyeccionExport.soloDenegados,
      ),
    );
  }

  List<HojaTorpedo> hojasDe(List<ScanRecord> records, FiltroData f) {
    return HojaTorpedoBuilder.build(
      records: FilterService.proyectarIntentos(
        records,
        f,
        ProyeccionExport.accesosOficiales,
      ),
      categoriaNombreDe: (_) => null,
    );
  }

  group('FilterService.proyectarIntentos', () {
    test('listaCompleta conserva solo los intentos del evento filtrado', () {
      final r = record('A', [
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8)),
        intento(Evento.desayunoDoble, DateTime(2026, 10, 9, 10)),
      ]);

      final result = FilterService.proyectarIntentos(
        [r],
        filtro(eventos: [Evento.desayunoDoble]),
        ProyeccionExport.listaCompleta,
      );

      expect(result, hasLength(1));
      expect(result.single.eventos, hasLength(1));
      expect(result.single.eventos.single.evento, Evento.desayunoDoble);
    });

    test('listaCompleta no arrastra eventos de otro día', () {
      final r = record('A', [
        intento(Evento.desayuno, DateTime(2026, 10, 8, 8)),
        intento(Evento.desayunoDoble, DateTime(2026, 10, 9, 10)),
      ]);

      final result = FilterService.proyectarIntentos(
        [r],
        filtro(),
        ProyeccionExport.listaCompleta,
      );

      expect(result.single.eventos, hasLength(1));
      expect(result.single.eventos.single.timestamp.day, 9);
    });

    test('soloDenegados deja el rechazo y descarta los válidos', () {
      final r = record('A', [
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8)),
        intento(
          Evento.desayuno,
          DateTime(2026, 10, 9, 9),
          status: ScanStatus.denied,
        ),
        intento(Evento.almuerzo, DateTime(2026, 10, 9, 12)),
      ]);

      final result = FilterService.proyectarIntentos(
        [r],
        filtro(tipos: [TipoDenegado.multiple]),
        ProyeccionExport.soloDenegados,
      );

      expect(result.single.eventos, hasLength(1));
      expect(result.single.eventos.single.status, ScanStatus.denied);
      expect(result.single.eventos.single.evento, Evento.desayuno);
    });

    test('accesosOficiales conserva la tupla completa del duplicado', () {
      final r = record('A', [
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8), puerta: '121'),
        intento(
          Evento.desayuno,
          DateTime(2026, 10, 9, 9),
          puerta: '131',
          status: ScanStatus.denied,
        ),
        intento(Evento.almuerzo, DateTime(2026, 10, 9, 12)),
      ]);

      final result = FilterService.proyectarIntentos(
        [r],
        filtro(tipos: [TipoDenegado.cruzado], puertas: ['131']),
        ProyeccionExport.accesosOficiales,
      );

      // La puerta del filtro es la del rechazo; viajan los dos intentos de la
      // tupla para que el PDF encuentre el válido.
      expect(result.single.eventos, hasLength(2));
      expect(result.single.eventos.map((e) => e.puerta), ['121', '131']);
    });

    test('un registro viejo sin eventos solo viaja en la lista completa', () {
      final viejo = ScanRecord(
        id: 'V',
        code: 'V',
        type: ScanType.solapine,
        scannedAt: dia.add(const Duration(hours: 8)),
        eventos: const [],
        status: ScanStatus.reserved,
      );

      expect(
        FilterService.proyectarIntentos(
          [viejo],
          filtro(),
          ProyeccionExport.listaCompleta,
        ),
        hasLength(1),
      );
      expect(
        FilterService.proyectarIntentos(
          [viejo],
          filtro(),
          ProyeccionExport.soloDenegados,
        ),
        isEmpty,
      );
      expect(
        FilterService.proyectarIntentos(
          [viejo],
          filtro(),
          ProyeccionExport.accesosOficiales,
        ),
        isEmpty,
      );
    });
  });

  group('Excel de la lista de accesos', () {
    test('filtrar por doble desayuno no exporta desayuno', () {
      final r = record('A', [
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8)),
        intento(Evento.desayunoDoble, DateTime(2026, 10, 9, 10)),
      ]);

      final filas = filasDe([r], filtro(eventos: [Evento.desayunoDoble]));

      expect(filas, hasLength(1));
      expect(filas.single[5], 'Doble desayuno');
    });

    test('sin filtro de tipo el duplicado viaja como Denegado', () {
      final r = record('A', [
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8)),
        intento(
          Evento.desayuno,
          DateTime(2026, 10, 9, 9),
          status: ScanStatus.denied,
        ),
      ]);

      final filas = filasDe([r], filtro());

      expect(filas, hasLength(2));
      expect(filas.where((fila) => fila[9] == 'Denegado'), hasLength(1));
      expect(filas.where((fila) => fila[9] == 'Acceso'), hasLength(1));
    });

    test('con filtro de tipo salen solo los rechazos del duplicado', () {
      final r = record('A', [
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8)),
        intento(
          Evento.desayuno,
          DateTime(2026, 10, 9, 9),
          status: ScanStatus.denied,
        ),
        intento(Evento.almuerzo, DateTime(2026, 10, 9, 12)),
      ]);

      final filas = filasDe([r], filtro(tipos: [TipoDenegado.multiple]));

      expect(filas, hasLength(1));
      expect(filas.single[5], 'Desayuno');
      expect(filas.single[9], 'Denegado');
      expect(filas.single[4], '09:00:00');
    });
  });

  group('PDF del modelo oficial', () {
    test('filtrar por doble desayuno no imprime desayuno', () {
      final r = record('A', [
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8)),
        intento(Evento.desayunoDoble, DateTime(2026, 10, 9, 10)),
      ]);

      final hojas = hojasDe([r], filtro(eventos: [Evento.desayunoDoble]));

      expect(hojas, hasLength(1));
      expect(hojas.single.evento, Evento.desayunoDoble);
      expect(hojas.single.filas, hasLength(1));
    });

    test('con filtro de duplicados imprime el acceso real y no el rechazo', () {
      final r = record('A', [
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8)),
        intento(
          Evento.desayuno,
          DateTime(2026, 10, 9, 9),
          status: ScanStatus.denied,
        ),
        intento(Evento.almuerzo, DateTime(2026, 10, 9, 12)),
      ]);

      final hojas = hojasDe([r], filtro(tipos: [TipoDenegado.multiple]));

      expect(hojas, hasLength(1));
      expect(hojas.single.evento, Evento.desayuno);
      expect(hojas.single.filas, hasLength(1));
      expect(hojas.single.puerta, '121');
      expect(hojas.single.total, 1);
    });

    test(
      'la puerta del rechazo no borra el acceso válido de la otra puerta',
      () {
        final r = record('A', [
          intento(Evento.desayuno, DateTime(2026, 10, 9, 8), puerta: '121'),
          intento(
            Evento.desayuno,
            DateTime(2026, 10, 9, 9),
            puerta: '131',
            status: ScanStatus.denied,
          ),
        ]);

        final hojas = hojasDe([
          r,
        ], filtro(tipos: [TipoDenegado.cruzado], puertas: ['131']));

        expect(hojas, hasLength(1));
        expect(hojas.single.puerta, '121');
        expect(hojas.single.filas, hasLength(1));
      },
    );

    test('un duplicado sin acceso válido no inventa una fila', () {
      final r = record('A', [
        intento(
          Evento.desayuno,
          DateTime(2026, 10, 9, 8),
          status: ScanStatus.denied,
        ),
        intento(
          Evento.desayuno,
          DateTime(2026, 10, 9, 9),
          status: ScanStatus.denied,
        ),
      ]);

      final hojas = hojasDe([r], filtro(tipos: [TipoDenegado.multiple]));

      expect(hojas, isEmpty);
    });
  });
}
