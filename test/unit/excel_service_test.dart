import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/data/services/excel_service.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';

void main() {
  ScanRecord record({
    required String code,
    String? nombre,
    String? solapin,
    String? area,
    required DateTime scannedAt,
    required List<EventoScan> eventos,
    ScanStatus status = ScanStatus.reserved,
    ScanType type = ScanType.solapine,
    String? tipoTarjeta,
  }) {
    return ScanRecord(
      id: code,
      code: code,
      type: type,
      tarjetaTipo: tipoTarjeta,
      scannedAt: scannedAt,
      personaNombre: nombre,
      personaSolapine: solapin,
      personaArea: area,
      eventos: eventos,
      status: status,
    );
  }

  group('ExcelService.headers', () {
    test('usa los encabezados del reporte oficial de lista de accesos', () {
      expect(ExcelService.headers, [
        'Nombre',
        'Solapín',
        'Área',
        'Fecha de acceso',
        'Hora de acceso',
        'Evento',
        'Complejo',
        'Comedor',
        'Puerta',
        'Estado',
        'Origen',
        'Tipo de credencial',
        'Tipo de tarjeta',
      ]);
    });
  });

  group('ExcelService.buildRows', () {
    test(
      'una persona con dos eventos deja dos filas, la más reciente primero',
      () {
        final r = record(
          code: 'ABC001',
          nombre: 'Juan Perez',
          solapin: 'T001',
          area: 'Facultad de Tecnologías Educativas',
          scannedAt: DateTime(2026, 10, 9, 8, 0),
          eventos: [
            EventoScan(
              evento: Evento.desayuno,
              timestamp: DateTime(2026, 10, 9, 8, 0, 5),
              puerta: '121',
            ),
            EventoScan(
              evento: Evento.almuerzo,
              timestamp: DateTime(2026, 10, 9, 12, 30, 45),
              puerta: '132',
            ),
          ],
        );

        final rows = ExcelService.buildRows([r]);

        expect(rows, hasLength(2));
        expect(rows[0], [
          'Juan Perez',
          'T001',
          'Facultad de Tecnologías Educativas',
          '09/10/2026',
          '12:30:45',
          'Almuerzo',
          'CC1',
          'C3',
          '132',
          'Acceso',
          'Escaneado',
          'Solapín',
          '',
        ]);
        expect(rows[1], [
          'Juan Perez',
          'T001',
          'Facultad de Tecnologías Educativas',
          '09/10/2026',
          '08:00:05',
          'Desayuno',
          'CC1',
          'C2',
          '121',
          'Acceso',
          'Escaneado',
          'Solapín',
          '',
        ]);
      },
    );

    test('las filas salen ordenadas por hora descendente', () {
      final temprano = record(
        code: 'A',
        solapin: 'A1',
        scannedAt: DateTime(2026, 10, 9, 7, 0),
        eventos: [
          EventoScan(
            evento: Evento.desayuno,
            timestamp: DateTime(2026, 10, 9, 7, 0),
            puerta: '111',
          ),
        ],
      );
      final tarde = record(
        code: 'B',
        solapin: 'B1',
        scannedAt: DateTime(2026, 10, 9, 13, 0),
        eventos: [
          EventoScan(
            evento: Evento.almuerzo,
            timestamp: DateTime(2026, 10, 9, 13, 0),
            puerta: '112',
          ),
        ],
      );

      final rows = ExcelService.buildRows([temprano, tarde]);

      expect(rows.map((r) => r[1]), ['B1', 'A1']);
    });

    test('los intentos denegados viajan con Estado "Denegado"', () {
      final r = record(
        code: 'ABC001',
        solapin: '001',
        scannedAt: DateTime(2026, 10, 9, 8, 0),
        status: ScanStatus.denied,
        eventos: [
          EventoScan(
            evento: Evento.desayuno,
            timestamp: DateTime(2026, 10, 9, 8, 0),
            puerta: '121',
            status: ScanStatus.reserved,
          ),
          EventoScan(
            evento: Evento.desayuno,
            timestamp: DateTime(2026, 10, 9, 9, 0),
            puerta: '121',
            status: ScanStatus.denied,
          ),
        ],
      );

      final rows = ExcelService.buildRows([r]);

      expect(rows, hasLength(2));
      // Orden por hora descendente: primero el rechazo de las 9.
      expect(rows[0][4], '09:00:00');
      expect(rows[0][9], 'Denegado');
      expect(rows[1][4], '08:00:00');
      expect(rows[1][9], 'Acceso');
    });

    test('cada intento viaja con su origen de ingreso', () {
      final r = record(
        code: 'ABC001',
        solapin: '001',
        scannedAt: DateTime(2026, 10, 9, 8, 0),
        eventos: [
          EventoScan(
            evento: Evento.desayuno,
            timestamp: DateTime(2026, 10, 9, 8, 0),
            canal: CanalIngreso.manual,
          ),
          EventoScan(
            evento: Evento.almuerzo,
            timestamp: DateTime(2026, 10, 9, 12, 0),
            canal: CanalIngreso.escaneado,
          ),
        ],
      );

      final rows = ExcelService.buildRows([r]);

      expect(rows[0][9], 'Acceso');
      expect(rows[0][10], 'Escaneado');
      expect(rows[1][9], 'Acceso');
      expect(rows[1][10], 'Torpedo');
    });

    test('el evento doble sale con su nombre visible ("Doble desayuno")', () {
      final r = record(
        code: 'ABC001',
        solapin: '001',
        scannedAt: DateTime(2026, 10, 9, 8, 0),
        eventos: [
          EventoScan(
            evento: Evento.desayunoDoble,
            timestamp: DateTime(2026, 10, 9, 8, 0),
            puerta: '121',
          ),
        ],
      );

      final rows = ExcelService.buildRows([r]);

      expect(rows.single[5], 'Doble desayuno');
    });

    test('sin puerta válida complejo y comedor quedan vacíos', () {
      final r = record(
        code: 'ABC001',
        solapin: '001',
        scannedAt: DateTime(2026, 10, 9, 8, 0),
        eventos: [
          EventoScan(
            evento: Evento.desayuno,
            timestamp: DateTime(2026, 10, 9, 8, 0),
          ),
        ],
      );

      final rows = ExcelService.buildRows([r]);

      expect(rows.single[6], isEmpty);
      expect(rows.single[7], isEmpty);
      expect(rows.single[8], isEmpty);
    });

    test(
      'registro concedido sin eventos deja una fila sin datos de evento',
      () {
        final r = record(
          code: 'XYZ999',
          scannedAt: DateTime(2026, 10, 9, 8, 30, 10),
          eventos: const [],
        );

        final rows = ExcelService.buildRows([r]);

        expect(rows, hasLength(1));
        expect(rows.single[3], '09/10/2026');
        expect(rows.single[4], '08:30:10');
        expect(rows.single[5], isEmpty);
        expect(rows.single[9], 'Acceso');
        // Sin intento no hay canal: la celda viaja vacía.
        expect(rows.single[10], isEmpty);
      },
    );

    test('registro viejo sin eventos y no concedido no deja fila', () {
      final r = record(
        code: 'XYZ999',
        scannedAt: DateTime(2026, 10, 9, 8, 0),
        eventos: const [],
        status: ScanStatus.inactive,
      );

      expect(ExcelService.buildRows([r]), isEmpty);
    });

    test('registro viejo sin eventos y denegado deja una fila "Denegado"', () {
      final r = record(
        code: 'XYZ999',
        scannedAt: DateTime(2026, 10, 9, 8, 0),
        eventos: const [],
        status: ScanStatus.denied,
      );

      final rows = ExcelService.buildRows([r]);

      expect(rows, hasLength(1));
      expect(rows.single[9], 'Denegado');
      expect(rows.single[10], isEmpty);
    });

    test('sin datos de persona deja el nombre y el área vacíos', () {
      final r = record(
        code: 'T99999',
        solapin: 'T99999', // ingreso manual: el solapín es lo único que hay
        scannedAt: DateTime(2026, 10, 18, 8, 0, 5),
        eventos: [
          EventoScan(
            evento: Evento.desayuno,
            timestamp: DateTime(2026, 10, 18, 8, 0, 5),
            puerta: '121',
          ),
        ],
      );

      final rows = ExcelService.buildRows([r]);

      expect(rows.single[0], isEmpty); // Nombre
      expect(rows.single[1], 'T99999'); // Credencial
      expect(rows.single[2], isEmpty); // Área
      expect(rows.single[9], 'Acceso');
      expect(rows.single[10], 'Escaneado');
    });

    test('la columna Solapín lleva el solapín público, no el código de barras',
        () {
      final r = record(
        code: 'T1118643',
        solapin: 'T171750',
        nombre: 'Juan Perez',
        scannedAt: DateTime(2026, 10, 9, 8, 0),
        eventos: [
          EventoScan(
            evento: Evento.desayuno,
            timestamp: DateTime(2026, 10, 9, 8, 0),
            puerta: '121',
          ),
        ],
      );

      final rows = ExcelService.buildRows([r]);

      expect(rows.single[1], 'T171750');
      expect(rows.single.contains('T1118643'), isFalse);
    });

    test('un registro sin credencial visible no exporta el código de barras', () {
      final r = record(
        code: 'T1118643',
        scannedAt: DateTime(2026, 10, 9, 8, 0),
        eventos: [
          EventoScan(
            evento: Evento.desayuno,
            timestamp: DateTime(2026, 10, 9, 8, 0),
            puerta: '121',
          ),
        ],
      );

      final rows = ExcelService.buildRows([r]);

      expect(rows.single[1], isEmpty);
      expect(rows.single.contains('T1118643'), isFalse);
    });
  });

  group('ExcelService.buildRows conserva el tipo de credencial', () {
    test('una tarjeta exporta Tarjeta y su tipo al final', () {
      final r = record(
        code: 'TAE0DDBJX20',
        solapin: 'TAE0DDBJX20',
        type: ScanType.tarjeta,
        tipoTarjeta: 'Nuevo Ingreso',
        scannedAt: DateTime(2026, 10, 9, 8, 0),
        eventos: [
          EventoScan(
            evento: Evento.desayuno,
            timestamp: DateTime(2026, 10, 9, 8, 0),
            puerta: '111',
          ),
        ],
      );

      final fila = ExcelService.buildRows([r]).single;

      expect(fila, hasLength(13));
      expect(fila[11], 'Tarjeta');
      expect(fila[12], 'Nuevo Ingreso');
      expect(fila[1], 'TAE0DDBJX20');
    });

    test('un solapín exporta Solapín y una celda vacía', () {
      final r = record(
        code: 'S1',
        solapin: 'S1',
        scannedAt: DateTime(2026, 10, 9, 8, 0),
        eventos: [
          EventoScan(
            evento: Evento.desayuno,
            timestamp: DateTime(2026, 10, 9, 8, 0),
            puerta: '111',
          ),
        ],
      );

      final fila = ExcelService.buildRows([r]).single;

      expect(fila, hasLength(13));
      expect(fila[11], 'Solapín');
      expect(fila[12], isEmpty);
    });

    test('un registro sin eventos también exporta el tipo', () {
      final r = ScanRecord(
        id: 'V',
        code: 'TAE0DDBJX20',
        type: ScanType.tarjeta,
        tarjetaTipo: 'Familiar',
        scannedAt: DateTime(2026, 10, 9, 8, 0),
        eventos: const [],
        status: ScanStatus.reserved,
      );

      final fila = ExcelService.buildRows([r]).single;

      expect(fila, hasLength(13));
      expect(fila[11], 'Tarjeta');
      expect(fila[12], 'Familiar');
    });
  });
}
