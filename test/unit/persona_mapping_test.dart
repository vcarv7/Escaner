import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/data/datasources/persona_api_datasource.dart';

void main() {
  group('PersonaApiDatasource.mapToPersona', () {
    test('mapea los campos y la fotoUrl', () {
      final persona = PersonaApiDatasource.mapToPersona({
        'id': 7,
        'codigoSolapin': 'ABC001',
        'solapin': '001',
        'nombreCompleto': 'Pedro Pérez',
        'categoriaResidente': 2,
        'fotoUrl': 'https://alimentacion-preview.din.uci.cu/media/fotos/7.jpg',
      });

      expect(persona, isNotNull);
      expect(persona!.idPersona, '7');
      expect(persona.codigoSolapin, 'ABC001');
      expect(persona.nombreCompleto, 'Pedro Pérez');
      expect(persona.categoriaResidente, 2);
      expect(
        persona.fotoUrl,
        'https://alimentacion-preview.din.uci.cu/media/fotos/7.jpg',
      );
    });

    test('fotoUrl vacía o ausente queda null', () {
      final vacia = PersonaApiDatasource.mapToPersona({
        'id': '1',
        'codigoSolapin': 'A1',
        'fotoUrl': '',
      });
      final ausente = PersonaApiDatasource.mapToPersona({
        'id': '1',
        'codigoSolapin': 'A1',
      });

      expect(vacia!.fotoUrl, isNull);
      expect(ausente!.fotoUrl, isNull);
    });

    test('ignora el campo pesado foto y no lo persiste', () {
      final pesada = List<String>.filled(5000, 'A').join();
      final persona = PersonaApiDatasource.mapToPersona({
        'id': '1',
        'codigoSolapin': 'A1',
        'nombreCompleto': 'Ana',
        'foto': 'data:image/jpeg;base64,$pesada',
        'fotoUrl': 'https://x/f.jpg',
      });

      expect(persona!.fotoUrl, 'https://x/f.jpg');
      expect(persona.toMap().containsKey('foto'), isFalse);
    });

    test('descarta registros sin id o sin codigoSolapin', () {
      expect(
        PersonaApiDatasource.mapToPersona({'codigoSolapin': 'A1'}),
        isNull,
      );
      expect(PersonaApiDatasource.mapToPersona({'id': '1'}), isNull);
    });
  });
}
