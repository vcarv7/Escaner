import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/data/services/filter_service.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';
import 'package:escaner_1/presentation/providers/settings_provider.dart';

void main() {
  final dia = DateTime(2026, 10, 9, 8, 30);

  ScanRecord record({
    required String code,
    Evento? evento,
    String? puerta,
    DateTime? scannedAt,
  }) {
    return ScanRecord(
      id: code,
      code: code,
      type: ScanType.solapine,
      scannedAt: scannedAt ?? dia,
      eventos: [
        if (evento != null)
          EventoScan(
            evento: evento,
            timestamp: scannedAt ?? dia,
            puerta: puerta,
          ),
      ],
      status: ScanStatus.reserved,
    );
  }

  FiltroData filtro({
    List<Evento> eventos = const [],
    List<String> puertas = const [],
  }) {
    return FiltroData(
      fecha: DateTime(2026, 10, 9),
      eventos: eventos,
      puertas: puertas,
    );
  }

  group('FilterService con selección múltiple', () {
    final records = [
      record(code: 'A', evento: Evento.desayuno, puerta: '111'),
      record(code: 'B', evento: Evento.almuerzo, puerta: '112'),
      record(code: 'C', evento: Evento.comida, puerta: '111'),
    ];

    test('listas vacías no filtran por evento ni puerta', () {
      final result = FilterService.aplicarFiltros(records, filtro());

      expect(result, hasLength(3));
    });

    test('varios eventos: basta que coincida uno (OR)', () {
      final result = FilterService.aplicarFiltros(
        records,
        filtro(eventos: [Evento.desayuno, Evento.comida]),
      );

      expect(result.map((r) => r.code), ['A', 'C']);
    });

    test('varias puertas: basta que coincida una (OR)', () {
      final result = FilterService.aplicarFiltros(
        records,
        filtro(puertas: ['112']),
      );

      expect(result.map((r) => r.code), ['B']);
    });

    test('eventos y puertas a la vez: AND entre dimensiones', () {
      final result = FilterService.aplicarFiltros(
        records,
        filtro(
          eventos: [Evento.desayuno, Evento.almuerzo],
          puertas: ['111'],
        ),
      );

      expect(result.map((r) => r.code), ['A']);
    });

    test('la fecha sigue filtrando igual', () {
      final otros = [
        ...records,
        record(
          code: 'D',
          evento: Evento.desayuno,
          puerta: '111',
          scannedAt: DateTime(2026, 10, 8),
        ),
      ];

      final result = FilterService.aplicarFiltros(
        otros,
        filtro(eventos: [Evento.desayuno]),
      );

      expect(result.map((r) => r.code), ['A']);
    });
  });

  group('FilterService con match por escaneo', () {
    ScanRecord multiEvento() => ScanRecord(
          id: 'P',
          code: 'P',
          type: ScanType.solapine,
          scannedAt: DateTime(2026, 10, 8, 8),
          eventos: [
            EventoScan(
              evento: Evento.desayuno,
              timestamp: DateTime(2026, 10, 8, 8),
              puerta: '111',
            ),
            EventoScan(
              evento: Evento.almuerzo,
              timestamp: DateTime(2026, 10, 9, 12),
              puerta: '222',
            ),
          ],
          status: ScanStatus.reserved,
        );

    test('un reescaneo en otro día aparece con el filtro de ESE día', () {
      final result = FilterService.aplicarFiltros(
        [multiEvento()],
        FiltroData(fecha: DateTime(2026, 10, 9)),
      );

      expect(result, hasLength(1));
    });

    test('fecha, evento y puerta deben coincidir en el MISMO escaneo', () {
      final result = FilterService.aplicarFiltros(
        [multiEvento()],
        FiltroData(
          fecha: DateTime(2026, 10, 9),
          eventos: [Evento.desayuno],
          puertas: ['222'],
        ),
      );

      expect(result, isEmpty);
    });

    test('filtro por puerta sola encuentra el escaneo de esa puerta', () {
      final result = FilterService.aplicarFiltros(
        [multiEvento()],
        FiltroData(
          fecha: DateTime(2026, 10, 9),
          puertas: ['222'],
        ),
      );

      expect(result, hasLength(1));
    });

    test('ultimoIntentoCoincidente devuelve el escaneo que matchea', () {
      final ref = FilterService.ultimoIntentoCoincidente(
        multiEvento(),
        FiltroData(fecha: DateTime(2026, 10, 8)),
      );

      expect(ref?.evento, Evento.desayuno);
      expect(ref?.puerta, '111');
    });

    test('ordenarPorIntentoCoincidente usa la hora del escaneo que matchea', () {
      final conUltimaGlobalTarde = ScanRecord(
        id: 'A',
        code: 'A',
        type: ScanType.solapine,
        scannedAt: DateTime(2026, 10, 8, 8),
        eventos: [
          EventoScan(
            evento: Evento.desayuno,
            timestamp: DateTime(2026, 10, 8, 8),
          ),
          EventoScan(
            evento: Evento.almuerzo,
            timestamp: DateTime(2026, 10, 9, 20),
          ),
        ],
        status: ScanStatus.reserved,
      );
      final conEscaneoMediodia = ScanRecord(
        id: 'B',
        code: 'B',
        type: ScanType.solapine,
        scannedAt: DateTime(2026, 10, 8, 12),
        eventos: [
          EventoScan(
            evento: Evento.desayuno,
            timestamp: DateTime(2026, 10, 8, 12),
          ),
        ],
        status: ScanStatus.reserved,
      );

      // Filtro del día 8: manda el escaneo del día 8 (B 12:00 > A 08:00),
      // aunque la última actividad global de A sea del día 9.
      final ordenados = FilterService.ordenarPorIntentoCoincidente(
        [conUltimaGlobalTarde, conEscaneoMediodia],
        FiltroData(fecha: DateTime(2026, 10, 8)),
      );

      expect(ordenados.map((r) => r.id), ['B', 'A']);
    });
  });

  group('FilterService - filtro por tipo de denegado', () {
    ScanRecord conTupla(String code, List<EventoScan> eventos) => ScanRecord(
          id: code,
          code: code,
          type: ScanType.solapine,
          scannedAt: eventos.first.timestamp,
          eventos: eventos,
          status: eventos.last.status,
        );

    EventoScan intento(
      Evento evento,
      DateTime timestamp,
      String puerta, {
      ScanStatus status = ScanStatus.reserved,
    }) =>
        EventoScan(
          evento: evento,
          timestamp: timestamp,
          puerta: puerta,
          status: status,
        );

    final multiple = conTupla('M', [
      intento(Evento.desayuno, DateTime(2026, 10, 9, 8), '121'),
      intento(Evento.desayuno, DateTime(2026, 10, 9, 9), '121',
          status: ScanStatus.denied),
    ]);
    final cruzado = conTupla('X', [
      intento(Evento.desayuno, DateTime(2026, 10, 9, 8), '121'),
      intento(Evento.desayuno, DateTime(2026, 10, 9, 9), '131',
          status: ScanStatus.denied),
    ]);
    final valido = conTupla('V', [
      intento(Evento.desayuno, DateTime(2026, 10, 9, 8), '121'),
    ]);

    FiltroData conTipos(List<TipoDenegado> tipos) => FiltroData(
          fecha: DateTime(2026, 10, 9),
          tiposDenegados: tipos,
        );

    test('sin tipos no filtra', () {
      final result = FilterService.aplicarFiltros(
          [multiple, cruzado, valido], conTipos(const []));

      expect(result, hasLength(3));
    });

    test('múltiple trae solo la tupla múltiple', () {
      final result = FilterService.aplicarFiltros(
          [multiple, cruzado, valido], conTipos([TipoDenegado.multiple]));

      expect(result.map((r) => r.code), ['M']);
    });

    test('cruzado trae solo la tupla cruzada', () {
      final result = FilterService.aplicarFiltros(
          [multiple, cruzado, valido], conTipos([TipoDenegado.cruzado]));

      expect(result.map((r) => r.code), ['X']);
    });

    test('ambos tipos suman (OR)', () {
      final result = FilterService.aplicarFiltros([multiple, cruzado, valido],
          conTipos([TipoDenegado.multiple, TipoDenegado.cruzado]));

      expect(result.map((r) => r.code), ['M', 'X']);
    });

    test('una tupla de otro día no clasifica con la fecha del filtro', () {
      final otroDia = conTupla('O', [
        intento(Evento.desayuno, DateTime(2026, 10, 8, 8), '121'),
        intento(Evento.desayuno, DateTime(2026, 10, 8, 9), '121',
            status: ScanStatus.denied),
      ]);

      final result = FilterService.aplicarFiltros(
          [otroDia], conTipos([TipoDenegado.multiple]));

      expect(result, isEmpty);
    });

    test('el evento del filtro manda sobre el tipo', () {
      final filtroAlmuerzo = FiltroData(
        fecha: DateTime(2026, 10, 9),
        eventos: [Evento.almuerzo],
        tiposDenegados: [TipoDenegado.multiple],
      );

      final result = FilterService.aplicarFiltros([multiple], filtroAlmuerzo);

      expect(result, isEmpty);
    });
  });
}
