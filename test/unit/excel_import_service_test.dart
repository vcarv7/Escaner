import 'dart:typed_data';
import 'package:excel_community/excel_community.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/data/services/excel_import_service.dart';
import 'package:escaner_1/data/services/excel_service.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';

/// Construye un xlsx en memoria con las filas dadas (celdas de texto).
Uint8List buildXlsx(List<List<String>> rows) {
  final excel = Excel.createExcel();
  final sheet = excel.tables.values.first;
  for (var r = 0; r < rows.length; r++) {
    for (var c = 0; c < rows[r].length; c++) {
      sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: c, rowIndex: r))
          .value = TextCellValue(
        rows[r][c],
      );
    }
  }
  return Uint8List.fromList(excel.encode()!);
}

const headers = [
  'Nombre',
  'Solapín',
  'Área',
  'Fecha de acceso',
  'Hora de acceso',
  'Evento',
  'Complejo',
  'Comedor',
  'Puerta',
];

void main() {
  group('ExcelImportService.parse', () {
    test('lee la lista de accesos con los encabezados oficiales', () {
      final bytes = buildXlsx([
        headers,
        [
          'Lester Rodriguez',
          'T103602',
          'Dirección de Gestión',
          '06/10/2026',
          '08:58:25',
          'Desayuno',
          'CC1',
          'C3',
          '132',
        ],
        [
          'Ana López',
          'F100489',
          'Facultad',
          '06/10/2026',
          '09:00:01',
          'Doble almuerzo',
          'CC1',
          'C3',
          '131',
        ],
      ]);

      final result = ExcelImportService.parse(bytes);

      expect(result, isNotNull);
      expect(result!.invalidas, 0);
      expect(result.filas, hasLength(2));
      final primera = result.filas.first;
      expect(primera.credencial, 'T103602');
      expect(primera.nombre, 'Lester Rodriguez');
      expect(primera.area, 'Dirección de Gestión');
      expect(primera.evento, Evento.desayuno);
      expect(primera.puerta, '132');
      expect(primera.timestamp, DateTime(2026, 10, 6, 8, 58, 25));
      expect(result.filas[1].evento, Evento.almuerzoDoble);
    });

    test('sin los encabezados requeridos devuelve null', () {
      final bytes = buildXlsx([
        ['Nombre', 'Fecha', 'Hora'],
        ['X', '06/10/2026', '08:00:00'],
      ]);

      expect(ExcelImportService.parse(bytes), isNull);
    });

    test('acepta el encabezado legado Credencial', () {
      final legacy = [...headers];
      legacy[1] = 'Credencial';
      final bytes = buildXlsx([
        legacy,
        ['Ana', 'F1', '', '06/10/2026', '08:00:00', 'Desayuno', '', '', '121'],
      ]);

      final result = ExcelImportService.parse(bytes);

      expect(result, isNotNull);
      expect(result!.filas.single.credencial, 'F1');
    });

    test('bytes que no son xlsx devuelven null', () {
      expect(ExcelImportService.parse(Uint8List.fromList([1, 2, 3])), isNull);
    });

    test('cuenta las filas inválidas y conserva las válidas', () {
      final bytes = buildXlsx([
        headers,
        ['Ok', 'T1', '', '06/10/2026', '08:00:00', 'Desayuno', '', '', '121'],
        [
          'Fecha mala',
          'T2',
          '',
          '2026-10-06',
          '08:00:00',
          'Desayuno',
          '',
          '',
          '121',
        ],
        [
          'Hora mala',
          'T3',
          '',
          '06/10/2026',
          '25:99',
          'Desayuno',
          '',
          '',
          '121',
        ],
        [
          'Evento raro',
          'T4',
          '',
          '06/10/2026',
          '08:00:00',
          'Merienda',
          '',
          '',
          '121',
        ],
        [
          'Sin solapín',
          '',
          '',
          '06/10/2026',
          '08:00:00',
          'Desayuno',
          '',
          '',
          '121',
        ],
        ['', '', '', '', '', '', '', '', ''],
      ]);

      final result = ExcelImportService.parse(bytes)!;

      expect(result.filas, hasLength(1));
      expect(result.filas.single.credencial, 'T1');
      expect(result.invalidas, 4);
    });

    test('usa la primera hoja con el formato reconocible', () {
      final excel = Excel.createExcel();
      excel.tables.values.first.cell(CellIndex.indexByString('A1')).value =
          TextCellValue('otra cosa');
      final segunda = excel['Accesos'];
      for (var c = 0; c < headers.length; c++) {
        segunda
            .cell(CellIndex.indexByColumnRow(columnIndex: c, rowIndex: 0))
            .value = TextCellValue(
          headers[c],
        );
      }
      segunda
          .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: 1))
          .value = TextCellValue(
        'T9',
      );
      segunda
          .cell(CellIndex.indexByColumnRow(columnIndex: 3, rowIndex: 1))
          .value = TextCellValue(
        '06/10/2026',
      );
      segunda
          .cell(CellIndex.indexByColumnRow(columnIndex: 4, rowIndex: 1))
          .value = TextCellValue(
        '08:00:00',
      );
      segunda
          .cell(CellIndex.indexByColumnRow(columnIndex: 5, rowIndex: 1))
          .value = TextCellValue(
        'Desayuno',
      );

      final result = ExcelImportService.parse(
        Uint8List.fromList(excel.encode()!),
      );

      expect(result, isNotNull);
      expect(result!.filas.single.credencial, 'T9');
    });

    test('respeta la columna Estado cuando viene', () {
      final bytes = buildXlsx([
        [...headers, 'Estado'],
        [
          'Ana López',
          'F1',
          '',
          '06/10/2026',
          '08:00:00',
          'Desayuno',
          '',
          '',
          '121',
          'Acceso',
        ],
        [
          'Ana López',
          'F1',
          '',
          '06/10/2026',
          '08:30:00',
          'Desayuno',
          '',
          '',
          '121',
          'Denegado',
        ],
        [
          'Luis',
          'F2',
          '',
          '06/10/2026',
          '09:00:00',
          'Desayuno',
          '',
          '',
          '131',
          '',
        ],
      ]);

      final result = ExcelImportService.parse(bytes)!;

      expect(result.filas[0].status, ScanStatus.reserved);
      expect(result.filas[1].status, ScanStatus.denied);
      expect(result.filas[2].status, ScanStatus.reserved);
    });

    test('sin columna Estado todos quedan concedidos', () {
      final bytes = buildXlsx([
        headers,
        ['Ana', 'F1', '', '06/10/2026', '08:00:00', 'Desayuno', '', '', '121'],
      ]);

      final result = ExcelImportService.parse(bytes)!;

      expect(result.filas.single.status, ScanStatus.reserved);
    });

    test('respeta la columna Origen cuando viene', () {
      final bytes = buildXlsx([
        [...headers, 'Estado', 'Origen'],
        [
          'Ana López',
          'F1',
          '',
          '06/10/2026',
          '08:00:00',
          'Desayuno',
          '',
          '',
          '121',
          'Acceso',
          'Escaneado',
        ],
        [
          'Luis',
          'F2',
          '',
          '06/10/2026',
          '09:00:00',
          'Desayuno',
          '',
          '',
          '131',
          'Acceso',
          'Torpedo',
        ],
      ]);

      final result = ExcelImportService.parse(bytes)!;

      expect(result.filas[0].canal, CanalIngreso.escaneado);
      expect(result.filas[1].canal, CanalIngreso.manual);
    });

    test('sin columna Origen todos quedan como escaneados', () {
      final bytes = buildXlsx([
        headers,
        ['Ana', 'F1', '', '06/10/2026', '08:00:00', 'Desayuno', '', '', '121'],
      ]);

      final result = ExcelImportService.parse(bytes)!;

      expect(result.filas.single.canal, CanalIngreso.escaneado);
    });
  });

  group('ExcelImportService.parseFecha/parseHora', () {
    test('fecha de texto dd/MM/yyyy y dd/MM/yy', () {
      expect(
        ExcelImportService.parseFecha(TextCellValue('06/10/2026')),
        DateTime(2026, 10, 6),
      );
      expect(
        ExcelImportService.parseFecha(TextCellValue('06/10/26')),
        DateTime(2026, 10, 6),
      );
      expect(
        ExcelImportService.parseFecha(TextCellValue('06/13/2026')),
        isNull,
      );
      expect(ExcelImportService.parseFecha(null), isNull);
    });

    test('fecha nativa de Excel', () {
      expect(
        ExcelImportService.parseFecha(
          const DateCellValue(year: 2026, month: 10, day: 6),
        ),
        DateTime(2026, 10, 6),
      );
      expect(
        ExcelImportService.parseFecha(
          const DateTimeCellValue(
            year: 2026,
            month: 10,
            day: 6,
            hour: 8,
            minute: 58,
            second: 25,
          ),
        ),
        DateTime(2026, 10, 6),
      );
    });

    test('hora de texto HH:mm:ss y HH:mm', () {
      expect(ExcelImportService.parseHora(TextCellValue('08:58:25')), (
        hour: 8,
        minute: 58,
        second: 25,
      ));
      expect(ExcelImportService.parseHora(TextCellValue('08:58')), (
        hour: 8,
        minute: 58,
        second: 0,
      ));
      expect(ExcelImportService.parseHora(TextCellValue('24:00')), isNull);
    });

    test('hora nativa de Excel', () {
      expect(
        ExcelImportService.parseHora(
          const TimeCellValue(hour: 8, minute: 58, second: 25),
        ),
        (hour: 8, minute: 58, second: 25),
      );
    });
  });

  group('ExcelImportService.normalizarEncabezado', () {
    test('tolera tildes, mayúsculas y espacios', () {
      expect(ExcelImportService.normalizarEncabezado('Área'), 'area');
      expect(
        ExcelImportService.normalizarEncabezado('  FECHA   DE ACCESO '),
        'fecha de acceso',
      );
      expect(
        ExcelImportService.normalizarEncabezado('Hora de acceso'),
        'hora de acceso',
      );
    });
  });

  group('ExcelImportService tipo de credencial', () {
    ScanRecord tarjeta() => ScanRecord(
      id: 't1',
      code: 'TAE0DDBJX20',
      type: ScanType.tarjeta,
      personaNombre: 'Raynel Jesus Rodriguez',
      personaSolapine: 'TAE0DDBJX20',
      tarjetaTipo: 'Nuevo Ingreso',
      scannedAt: DateTime(2026, 10, 9, 8, 0),
      eventos: [
        EventoScan(
          evento: Evento.desayuno,
          timestamp: DateTime(2026, 10, 9, 8, 0),
          puerta: '111',
        ),
      ],
      status: ScanStatus.reserved,
    );

    test('round-trip export→import conserva tarjeta y su tipo', () {
      final filas = ExcelService.buildRows([tarjeta()]);
      final bytes = buildXlsx([ExcelService.headers, ...filas]);

      final result = ExcelImportService.parse(bytes);

      expect(result, isNotNull);
      expect(result!.invalidas, 0);
      expect(result.filas, hasLength(1));
      expect(result.filas.single.tipoCredencial, ScanType.tarjeta);
      expect(result.filas.single.tipoTarjeta, 'Nuevo Ingreso');
      expect(result.filas.single.credencial, 'TAE0DDBJX20');
    });

    test('un archivo viejo sin las columnas se lee como solapín', () {
      final bytes = buildXlsx([
        headers,
        [
          'Lester Rodriguez',
          'T103602',
          'Dirección de Gestión',
          '06/10/2026',
          '08:58:25',
          'Desayuno',
          'CC1',
          'C3',
          '132',
        ],
      ]);

      final result = ExcelImportService.parse(bytes);

      expect(result, isNotNull);
      expect(result!.filas.single.tipoCredencial, ScanType.solapine);
      expect(result.filas.single.tipoTarjeta, isNull);
    });

    test('tolera mayúsculas en los encabezados nuevos', () {
      final filas = ExcelService.buildRows([tarjeta()]);
      final cabecera = [
        for (final nombre in ExcelService.headers) nombre.toUpperCase(),
      ];
      final bytes = buildXlsx([cabecera, ...filas]);

      final result = ExcelImportService.parse(bytes);

      expect(result, isNotNull);
      expect(result!.filas.single.tipoCredencial, ScanType.tarjeta);
      expect(result.filas.single.tipoTarjeta, 'Nuevo Ingreso');
    });

    test('un valor desconocido en tipo de credencial cae a solapín', () {
      final filas = ExcelService.buildRows([tarjeta()]);
      final cabecera = List<String>.from(ExcelService.headers);
      final fila = List<String>.from(filas.single)
        ..[11] = 'Credencial desconocida';
      final bytes = buildXlsx([cabecera, fila]);

      final result = ExcelImportService.parse(bytes);

      expect(result!.filas.single.tipoCredencial, ScanType.solapine);
    });
  });
}
