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
    ScanType type = ScanType.solapine,
    String? tarjetaTipo,
  }) {
    return ScanRecord(
      id: code,
      code: code,
      type: type,
      tarjetaTipo: tarjetaTipo,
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

    test('intentosCoincidentes devuelve el acceso del día filtrado', () {
      final items = FilterService.intentosCoincidentes(
        [multiEvento()],
        FiltroData(fecha: DateTime(2026, 10, 8)),
      );

      expect(items, hasLength(1));
      expect(items.single.intento?.evento, Evento.desayuno);
      expect(items.single.intento?.puerta, '111');
    });

    test('intentosCoincidentes ordena por el intento que matchea', () {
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
      final ordenados = FilterService.intentosCoincidentes(
        [conUltimaGlobalTarde, conEscaneoMediodia],
        FiltroData(fecha: DateTime(2026, 10, 8)),
      );

      expect(ordenados.map((item) => item.record.id), ['B', 'A']);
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

  group('FilterService - filtro por canal de ingreso', () {
    ScanRecord conIntentos(String code, List<EventoScan> eventos) => ScanRecord(
          id: code,
          code: code,
          type: ScanType.solapine,
          scannedAt: eventos.first.timestamp,
          eventos: eventos,
          status: eventos.last.status,
        );

    EventoScan intento(
      Evento evento,
      DateTime timestamp, {
      CanalIngreso canal = CanalIngreso.escaneado,
      ScanStatus status = ScanStatus.reserved,
    }) =>
        EventoScan(
          evento: evento,
          timestamp: timestamp,
          puerta: '121',
          canal: canal,
          status: status,
        );

    final camara = conIntentos('C', [
      intento(Evento.desayuno, DateTime(2026, 10, 9, 8)),
    ]);
    final torpedo = conIntentos('T', [
      intento(Evento.desayuno, DateTime(2026, 10, 9, 8),
          canal: CanalIngreso.manual),
    ]);
    // Escaneó y luego el FAB lo repitió: el segundo intento quedó denegado.
    final torpedoDuplicado = conIntentos('D', [
      intento(Evento.desayuno, DateTime(2026, 10, 9, 8)),
      intento(Evento.desayuno, DateTime(2026, 10, 9, 9),
          canal: CanalIngreso.manual, status: ScanStatus.denied),
    ]);

    FiltroData conCanales(List<CanalIngreso> canales) => FiltroData(
          fecha: DateTime(2026, 10, 9),
          canales: canales,
        );

    test('sin canales no filtra', () {
      final result = FilterService.aplicarFiltros(
          [camara, torpedo], conCanales(const []));

      expect(result, hasLength(2));
    });

    test('escaneado trae solo los intentos de cámara', () {
      final result = FilterService.aplicarFiltros(
          [camara, torpedo], conCanales([CanalIngreso.escaneado]));

      expect(result.map((r) => r.code), ['C']);
    });

    test('torpedo trae los registros con algún intento manual, aunque falle',
        () {
      final result = FilterService.aplicarFiltros(
          [camara, torpedo, torpedoDuplicado],
          conCanales([CanalIngreso.manual]));

      expect(result.map((r) => r.code), ['T', 'D']);
    });

    test('un registro sin eventos no pasa ningún filtro de canal', () {
      final sinEventos = ScanRecord(
        id: 'E',
        code: 'E',
        type: ScanType.solapine,
        scannedAt: DateTime(2026, 10, 9, 8),
        eventos: const [],
        status: ScanStatus.reserved,
      );

      final result = FilterService.aplicarFiltros(
          [sinEventos], conCanales([CanalIngreso.escaneado]));

      expect(result, isEmpty);
    });

    test('el canal debe coincidir en el MISMO intento que evento y fecha', () {
      // Mañana escaneó el almuerzo; el torpedo del desayuno fue otro día.
      final mixto = conIntentos('M', [
        intento(Evento.almuerzo, DateTime(2026, 10, 9, 12)),
        intento(Evento.desayuno, DateTime(2026, 10, 8, 8),
            canal: CanalIngreso.manual),
      ]);

      final result = FilterService.aplicarFiltros(
        [mixto],
        FiltroData(
          fecha: DateTime(2026, 10, 9),
          eventos: [Evento.desayuno],
          canales: [CanalIngreso.manual],
        ),
      );

      expect(result, isEmpty);
    });

    test('intentosCoincidentes cuenta torpedos por acceso, no por persona', () {
      final dosTorpedos = conIntentos('V', [
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8),
            canal: CanalIngreso.manual),
        intento(Evento.almuerzo, DateTime(2026, 10, 9, 12),
            canal: CanalIngreso.manual),
      ]);

      final items = FilterService.intentosCoincidentes(
        [camara, dosTorpedos],
        FiltroData(fecha: DateTime(2026, 10, 9)),
      );

      expect(items, hasLength(3));
      expect(items.where((item) => item.tienePaseManualValido), hasLength(2));
    });

    test('un duplicado denegado no borra el torpedo del mismo día', () {
      // Entró a mano (válido) y el FAB lo repitió: la referencia del acceso es
      // el denegado, pero el torpedo sí cogió comida.
      final torpedoRepetido = conIntentos('R', [
        intento(Evento.desayuno, DateTime(2026, 10, 9, 8),
            canal: CanalIngreso.manual),
        intento(Evento.desayuno, DateTime(2026, 10, 9, 9),
            canal: CanalIngreso.manual, status: ScanStatus.denied),
      ]);

      final items = FilterService.intentosCoincidentes(
        [camara, torpedoRepetido],
        FiltroData(fecha: DateTime(2026, 10, 9)),
      );

      // Un solo acceso por (persona, día, evento)…
      final repetido = items.firstWhere((i) => i.record.code == 'R');
      expect(items.where((i) => i.record.code == 'R'), hasLength(1));
      // …con la referencia denegada, pero el pase manual válido sí cuenta.
      expect(repetido.intento?.status, ScanStatus.denied);
      expect(repetido.tienePaseManualValido, isTrue);
    });

    test('un manual denegado no suma torpedo si el pase fue por cámara', () {
      final items = FilterService.intentosCoincidentes(
        [camara, torpedoDuplicado],
        FiltroData(fecha: DateTime(2026, 10, 9)),
      );

      expect(
        items.singleWhere((i) => i.record.code == 'D').tienePaseManualValido,
        isFalse,
      );
    });

    test('el torpedo respeta fecha, evento y puerta del filtro', () {
      final items = FilterService.intentosCoincidentes(
        [torpedo],
        FiltroData(
          fecha: DateTime(2026, 10, 9),
          eventos: [Evento.almuerzo],
        ),
      );

      expect(items, isEmpty);
    });
  });

  group('FilterService - un acceso por persona, día y evento', () {
    ScanRecord persona(String code, List<EventoScan> eventos) => ScanRecord(
          id: code,
          code: code,
          type: ScanType.solapine,
          scannedAt: eventos.first.timestamp,
          eventos: eventos,
          status: ScanStatus.reserved,
        );

    EventoScan pase(
      Evento evento,
      DateTime timestamp, {
      String puerta = '121',
      CanalIngreso canal = CanalIngreso.escaneado,
      ScanStatus status = ScanStatus.reserved,
    }) =>
        EventoScan(
          evento: evento,
          timestamp: timestamp,
          puerta: puerta,
          canal: canal,
          status: status,
        );

    test('dos días de la misma persona dejan dos accesos, el más nuevo '
        'primero', () {
      // El caso del issue #76: pasó el 11 y volvió a pasar el 20.
      final regular = persona('P', [
        pase(Evento.desayuno, DateTime(2026, 11, 11, 7, 30)),
        pase(Evento.desayuno, DateTime(2026, 11, 20, 7, 40)),
      ]);

      final items = FilterService.intentosCoincidentes([
        regular,
      ], FiltroData(
        fecha: DateTime(2026, 11, 20),
        tipoRango: TipoRangoFecha.personalizado,
        fechaInicio: DateTime(2026, 11, 1),
        fechaFin: DateTime(2026, 11, 30),
      ));

      expect(items, hasLength(2));
      expect(
        items.map((item) => item.intento?.timestamp.day),
        [20, 11],
      );
      expect(items.every((item) => item.record.id == 'P'), isTrue);
    });

    test('desayuno y almuerzo del mismo día son dos accesos', () {
      final regular = persona('P', [
        pase(Evento.desayuno, DateTime(2026, 11, 11, 7, 30)),
        pase(Evento.almuerzo, DateTime(2026, 11, 11, 12, 15)),
      ]);

      final items = FilterService.intentosCoincidentes([
        regular,
      ], FiltroData(fecha: DateTime(2026, 11, 11)));

      expect(items, hasLength(2));
      expect(
        items.map((item) => item.intento?.evento),
        [Evento.almuerzo, Evento.desayuno],
      );
    });

    test('el mismo evento en dos puertas del día es un solo acceso', () {
      final cruzado = persona('P', [
        pase(Evento.desayuno, DateTime(2026, 11, 11, 7, 30), puerta: '121'),
        pase(
          Evento.desayuno,
          DateTime(2026, 11, 11, 8, 0),
          puerta: '131',
          status: ScanStatus.denied,
        ),
      ]);

      final items = FilterService.intentosCoincidentes([
        cruzado,
      ], FiltroData(fecha: DateTime(2026, 11, 11)));

      expect(items, hasLength(1));
      // La referencia es el último intento del acceso: el denegado.
      expect(items.single.intento?.puerta, '131');
      expect(items.single.intento?.status, ScanStatus.denied);
    });

    test('el filtro de puerta acota el acceso a esa puerta', () {
      final regular = persona('P', [
        pase(Evento.desayuno, DateTime(2026, 11, 11, 7, 30), puerta: '121'),
        pase(Evento.desayuno, DateTime(2026, 11, 12, 7, 30), puerta: '131'),
      ]);

      final items = FilterService.intentosCoincidentes([
        regular,
      ], FiltroData(fecha: DateTime(2026, 11, 11), puertas: ['131']));

      expect(items, isEmpty);
    });

    test('el filtro de tipo de denegado descarta los accesos sin clasificar',
        () {
      final multiple = persona('M', [
        pase(Evento.desayuno, DateTime(2026, 11, 11, 7, 30)),
        pase(
          Evento.desayuno,
          DateTime(2026, 11, 11, 8, 0),
          status: ScanStatus.denied,
        ),
      ]);
      final limpio = persona('L', [
        pase(Evento.almuerzo, DateTime(2026, 11, 11, 12, 15)),
      ]);

      final items = FilterService.intentosCoincidentes(
        [multiple, limpio],
        FiltroData(
          fecha: DateTime(2026, 11, 11),
          tiposDenegados: [TipoDenegado.multiple],
        ),
      );

      expect(items, hasLength(1));
      expect(items.single.record.id, 'M');
      expect(items.single.intento?.status, ScanStatus.denied);
    });

    test('un registro viejo sin eventos sigue listándose por su fecha', () {
      final viejo = ScanRecord(
        id: 'V',
        code: 'V',
        type: ScanType.tarjeta,
        scannedAt: DateTime(2026, 11, 11, 9),
        eventos: const [],
        status: ScanStatus.reserved,
      );

      final items = FilterService.intentosCoincidentes([
        viejo,
      ], FiltroData(fecha: DateTime(2026, 11, 11)));

      expect(items, hasLength(1));
      expect(items.single.intento, isNull);
      expect(items.single.clave, DateTime(2026, 11, 11, 9));
    });
  });

  group('FilterService por credencial', () {
    final registros = [
      record(code: 'SOL', evento: Evento.desayuno),
      record(
        code: 'TAR-NUEVO',
        evento: Evento.desayuno,
        type: ScanType.tarjeta,
        tarjetaTipo: 'Nuevo Ingreso',
      ),
      record(
        code: 'TAR-FAM',
        evento: Evento.desayuno,
        type: ScanType.tarjeta,
        tarjetaTipo: 'Familiar',
      ),
    ];

    FiltroData porCredencial(
      List<ScanType> credenciales, {
      List<String> tiposTarjeta = const [],
    }) {
      return FiltroData(
        fecha: DateTime(2026, 10, 9),
        credenciales: credenciales,
        tiposTarjeta: tiposTarjeta,
      );
    }

    test('solo tarjetas deja las tarjetas', () {
      final result = FilterService.aplicarFiltros(
        registros,
        porCredencial([ScanType.tarjeta]),
      );

      expect(result.map((r) => r.code), ['TAR-NUEVO', 'TAR-FAM']);
    });

    test('solo solapines deja los solapines', () {
      final result = FilterService.aplicarFiltros(
        registros,
        porCredencial([ScanType.solapine]),
      );

      expect(result.map((r) => r.code), ['SOL']);
    });

    test('sin credenciales elegidas no restringe', () {
      final result = FilterService.aplicarFiltros(registros, porCredencial([]));

      expect(result, hasLength(3));
    });

    test('el tipo de tarjeta compara sin mayúsculas ni tildes', () {
      final result = FilterService.aplicarFiltros(
        registros,
        porCredencial(const [], tiposTarjeta: ['nuévo ingreso']),
      );

      expect(result.map((r) => r.code), ['TAR-NUEVO']);
    });

    test('el tipo de tarjeta excluye los solapines', () {
      final result = FilterService.aplicarFiltros(
        registros,
        porCredencial(const [], tiposTarjeta: ['Familiar']),
      );

      expect(result.map((r) => r.code), ['TAR-FAM']);
    });

    test('sin tarjeta seleccionada el tipo de tarjeta se ignora', () {
      final result = FilterService.aplicarFiltros(
        registros,
        porCredencial([ScanType.solapine], tiposTarjeta: ['Familiar']),
      );

      expect(result.map((r) => r.code), ['SOL']);
    });

    test('una tarjeta sin tipo no matchea un tipo elegido', () {
      final sinTipo = record(
        code: 'TAR-VIEJA',
        evento: Evento.desayuno,
        type: ScanType.tarjeta,
      );

      final result = FilterService.aplicarFiltros(
        [sinTipo],
        porCredencial(const [], tiposTarjeta: ['Familiar']),
      );

      expect(result, isEmpty);
    });

    test('intentosCoincidentes respeta la credencial', () {
      final items = FilterService.intentosCoincidentes(
        registros,
        porCredencial([ScanType.tarjeta]),
      );

      expect(
        items.map((item) => item.record.code),
        unorderedEquals(['TAR-NUEVO', 'TAR-FAM']),
      );
    });

    test('un registro sin eventos también respeta la credencial', () {
      final viejo = record(code: 'V', type: ScanType.tarjeta);

      expect(
        FilterService.aplicarFiltros([viejo], porCredencial([ScanType.solapine])),
        isEmpty,
      );
      expect(
        FilterService.aplicarFiltros([viejo], porCredencial([ScanType.tarjeta])),
        hasLength(1),
      );
    });
  });
}
