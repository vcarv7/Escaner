import 'package:escaner_1/data/datasources/tarjeta_api_datasource.dart';
import 'package:escaner_1/domain/entities/tarjeta.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// Un registro real del endpoint de preview, con la persona asignada como
  /// hash (tipo `persona`).
  Map<String, dynamic> tarjetaDePersona() => {
    'id': 1623,
    'codigo': 'TAE0DDBJX20',
    'numeroSerie': '000001',
    'estadoTarjetaNombre': 'Con Acceso',
    'tipoTarjetaNombre': 'Nuevo Ingreso',
    'activo': true,
    'asignacionId': 602,
    'personaAsignadaId': '0fa9dce430598b4a2d26fb6e9ce1320a',
    'personaAsignadaTipo': 'persona',
    'personaAsignadaNombre': 'Raynel Jesús Rodríguez Solórzano',
    'personaAsignadaCi': '06091769049',
    'personaAsignadaSolapin': 'E524755',
    'personaAsignadaEstructura': 'CDFB107',
    'tienePersonaAsignada': true,
    'fechaInicioConfiguracion': '2026-10-17',
    'fechaFinConfiguracion': '2026-10-25',
    'eventosConfiguracion': [
      {'id': 1, 'nombre': 'Desayuno'},
      {'id': 2, 'nombre': 'Almuerzo'},
      {'id': 3, 'nombre': 'Comida'},
    ],
    'configuracionesActivas': 27,
    'fechaRegistro': '2026-10-15T11:50:36.680521-04:00',
  };

  group('Tarjeta.fromMap', () {
    test('mapea los cuatro campos que muestra la card', () {
      final tarjeta = TarjetaApiDatasource.mapToTarjeta(tarjetaDePersona());

      expect(tarjeta.personaAsignadaNombre, 'Raynel Jesús Rodríguez Solórzano');
      expect(tarjeta.estadoNombre, 'Con Acceso');
      expect(tarjeta.tipoNombre, 'Nuevo Ingreso');
      expect(tarjeta.fechaFinConfiguracion, DateTime(2026, 10, 25));
    });

    test('mapea el resto del registro', () {
      final tarjeta = TarjetaApiDatasource.mapToTarjeta(tarjetaDePersona());

      expect(tarjeta.id, 1623);
      expect(tarjeta.codigo, 'TAE0DDBJX20');
      expect(tarjeta.numeroSerie, '000001');
      expect(tarjeta.activo, isTrue);
      expect(tarjeta.asignacionId, 602);
      expect(tarjeta.personaAsignadaCi, '06091769049');
      expect(tarjeta.personaAsignadaSolapin, 'E524755');
      expect(tarjeta.personaAsignadaEstructura, 'CDFB107');
      expect(tarjeta.fechaInicioConfiguracion, DateTime(2026, 10, 17));
      expect(tarjeta.configuracionesActivas, 27);
      expect(tarjeta.eventosConfiguracion, ['Desayuno', 'Almuerzo', 'Comida']);
      expect(tarjeta.esDePersona, isTrue);
    });

    // El API entrega el id de la persona como hash en las tarjetas de tipo
    // `persona` y como entero en las de `torpedo` (son tablas distintas). El
    // índice de búsqueda y la comparación con el catálogo trabajan en texto.
    test('normaliza a texto el id numérico de un torpedo', () {
      final tarjeta = TarjetaApiDatasource.mapToTarjeta({
        'id': 1624,
        'codigo': 'TAA836LSO4B',
        'numeroSerie': '000002',
        'estadoTarjetaNombre': 'Con Acceso',
        'tipoTarjetaNombre': 'Nuevo Ingreso',
        'personaAsignadaId': 595,
        'personaAsignadaTipo': 'torpedo',
        'personaAsignadaNombre': 'Laura Llovet Santos',
        'personaAsignadaCi': '00102979858',
        'personaAsignadaSolapin': null,
        'personaAsignadaEstructura': null,
      });

      expect(tarjeta.personaAsignadaId, '595');
      expect(tarjeta.esDePersona, isFalse);
      expect(tarjeta.personaAsignadaSolapin, isNull);
      expect(tarjeta.personaAsignadaEstructura, isNull);
    });

    test('sin fecha de configuración deja la fecha en null', () {
      final tarjeta = TarjetaApiDatasource.mapToTarjeta({
        'codigo': 'TAXXXXXXX00',
        'fechaFinConfiguracion': null,
        'fechaInicioConfiguracion': '',
      });

      expect(tarjeta.fechaFinConfiguracion, isNull);
      expect(tarjeta.fechaInicioConfiguracion, isNull);
    });

    test('un registro vacío no rompe el mapeo', () {
      final tarjeta = TarjetaApiDatasource.mapToTarjeta({});

      expect(tarjeta.id, 0);
      expect(tarjeta.codigo, isEmpty);
      expect(tarjeta.personaAsignadaNombre, isEmpty);
      expect(tarjeta.eventosConfiguracion, isEmpty);
    });
  });

  group('Tarjeta.toMap', () {
    test('lo que se guarda en disco se vuelve a leer igual', () {
      final original = TarjetaApiDatasource.mapToTarjeta(tarjetaDePersona());
      final restaurada = Tarjeta.fromMap(original.toMap());

      expect(restaurada.id, original.id);
      expect(restaurada.codigo, original.codigo);
      expect(restaurada.numeroSerie, original.numeroSerie);
      expect(restaurada.estadoNombre, original.estadoNombre);
      expect(restaurada.tipoNombre, original.tipoNombre);
      expect(restaurada.personaAsignadaId, original.personaAsignadaId);
      expect(restaurada.personaAsignadaNombre, original.personaAsignadaNombre);
      expect(restaurada.fechaFinConfiguracion, original.fechaFinConfiguracion);
      expect(restaurada.eventosConfiguracion, original.eventosConfiguracion);
    });

    test('serializa las fechas como las entrega el API (sin hora)', () {
      final tarjeta = Tarjeta.fromMap(tarjetaDePersona());
      final map = tarjeta.toMap();

      expect(map['fechaFinConfiguracion'], '2026-10-25');
      expect(map['fechaInicioConfiguracion'], '2026-10-17');
    });
  });
}
