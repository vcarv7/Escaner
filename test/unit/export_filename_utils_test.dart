import 'package:flutter_test/flutter_test.dart';

import 'package:escaner_1/core/utils/date_utils.dart';
import 'package:escaner_1/core/utils/export_filename_utils.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/filtro_data.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';

void main() {
  // El prefijo correcto se obtiene del mismo helper para no depender del
  // reloj de la máquina si el test cruza la medianoche.
  final base = DateUtils.getListaAccesosFileName();
  final prefijo = base.substring(0, base.indexOf('-lista_de_accesos'));

  FiltroData filtro({List<Evento> eventos = const []}) =>
      FiltroData(fecha: DateTime(2026, 11, 9), eventos: eventos);

  test('sin evento conserva el nombre corto actual', () {
    final nombre = ExportFilenameUtils.nombreListaAccesos(
      filtro(),
      extension: 'xlsx',
    );

    expect(nombre, '$prefijo-lista_de_accesos.xlsx');
  });

  test('un evento entra entre la fecha y la lista', () {
    final nombre = ExportFilenameUtils.nombreListaAccesos(
      filtro(eventos: [Evento.desayuno]),
      extension: 'xlsx',
    );

    expect(nombre, '$prefijo-desayuno-lista_de_accesos.xlsx');
  });

  test('el evento doble se slugifica sin espacios', () {
    final nombre = ExportFilenameUtils.nombreListaAccesos(
      filtro(eventos: [Evento.desayunoDoble]),
      extension: 'pdf',
    );

    expect(nombre, '$prefijo-doble-desayuno-lista_de_accesos.pdf');
  });

  test('dos o más eventos usan varios para no alargar el nombre', () {
    final nombre = ExportFilenameUtils.nombreListaAccesos(
      filtro(eventos: [Evento.desayuno, Evento.almuerzo]),
      extension: 'xlsx',
    );

    expect(nombre, '$prefijo-varios-lista_de_accesos.xlsx');
  });

  test('resumen de filtros para el encabezado del PDF', () {
    final resumen = ExportFilenameUtils.resumenFiltros(
      FiltroData(
        fecha: DateTime(2026, 11, 9),
        tipoRango: TipoRangoFecha.predefinido,
        predefinido: RangoPredefinido.hoy,
        eventos: const [Evento.desayuno],
        puertas: const ['111'],
        tiposDenegados: const [TipoDenegado.multiple],
      ),
    );

    expect(resumen, contains('Fecha: Hoy'));
    expect(resumen, contains('Eventos: Desayuno'));
    expect(resumen, contains('Puertas: 111'));
    expect(resumen, contains('Denegados: Múltiple'));
    // Sin filtro de origen se dice explícitamente que entran todos.
    expect(resumen, contains('Origen: Todos'));
  });

  test('el resumen del PDF nombra los canales seleccionados', () {
    final resumen = ExportFilenameUtils.resumenFiltros(
      FiltroData(
        fecha: DateTime(2026, 11, 9),
        canales: const [CanalIngreso.escaneado, CanalIngreso.manual],
      ),
    );

    expect(resumen, contains('Origen: Escaneado, Torpedo'));
  });

  test('usa la fecha de hoy, no la fecha del filtro', () {
    final nombre = ExportFilenameUtils.nombreListaAccesos(
      FiltroData(fecha: DateTime(2020, 1, 1), eventos: const [Evento.comida]),
      extension: 'xlsx',
    );

    expect(nombre, startsWith('$prefijo-comida-'));
    expect(nombre, isNot(contains('01-01-2020')));
  });
}
