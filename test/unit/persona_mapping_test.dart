import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/data/datasources/persona_api_datasource.dart';

void main() {
  group('PersonaApiDatasource.mapToPersona', () {
    test('mapea los campos cuando vienen completos', () {
      final persona = PersonaApiDatasource.mapToPersona({
        'id': 7,
        'codigoSolapin': 'ABC001',
        'solapin': '001',
        'nombreCompleto': 'Pedro Pérez',
        'categoriaResidente': 2,
      });

      expect(persona, isNotNull);
      expect(persona!.idPersona, '7');
      expect(persona.codigoSolapin, 'ABC001');
      expect(persona.solapin, '001');
      expect(persona.nombreCompleto, 'Pedro Pérez');
      expect(persona.categoriaResidente, 2);
    });

    test('acepta personas solo con solapin (sin codigoSolapin)', () {
      final persona = PersonaApiDatasource.mapToPersona({
        'id': '1',
        'codigoSolapin': '',
        'solapin': '12345',
        'nombreCompleto': 'Ana',
      });

      expect(persona, isNotNull);
      expect(persona!.codigoSolapin, isEmpty);
      expect(persona.solapin, '12345');
    });

    test('acepta personas solo con codigoSolapin', () {
      final persona = PersonaApiDatasource.mapToPersona({
        'id': '1',
        'codigoSolapin': 'ABC001',
      });

      expect(persona, isNotNull);
      expect(persona!.solapin, isEmpty);
    });

    test('acepta un id vacío: el escaneo resuelve por código', () {
      final persona = PersonaApiDatasource.mapToPersona({
        'codigoSolapin': 'ABC001',
      });

      expect(persona, isNotNull);
      expect(persona!.idPersona, isEmpty);
    });

    test('descarta solo cuando no hay ningún código usable', () {
      expect(
        PersonaApiDatasource.mapToPersona({'id': '1', 'nombreCompleto': 'X'}),
        isNull,
      );
      expect(PersonaApiDatasource.mapToPersona({}), isNull);
    });
  });
}
