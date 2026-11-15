import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/domain/entities/persona.dart';

void main() {
  group('Persona', () {
    group('constructor', () {
      test('aplica los valores por defecto de los campos opcionales', () {
        const persona = Persona(
          idPersona: '1',
          codigoSolapin: 'ABC001',
          solapin: '001',
          nombreCompleto: 'Juan Perez',
        );

        expect(persona.area, isEmpty);
        expect(persona.categoriaResidente, isNull);
        expect(persona.categoriaId, isNull);
        expect(persona.ci, isNull);
        expect(persona.fotoUrl, isNull);
      });
    });

    group('fromMap', () {
      test('crea Persona desde un mapa válido', () {
        final map = {
          'idPersona': '1',
          'codigoSolapin': 'ABC001',
          'solapin': '001',
          'nombreCompleto': 'Juan Perez',
          'area': 'Facultad',
        };

        final persona = Persona.fromMap(map);

        expect(persona.idPersona, equals('1'));
        expect(persona.codigoSolapin, equals('ABC001'));
        expect(persona.solapin, equals('001'));
        expect(persona.nombreCompleto, equals('Juan Perez'));
        expect(persona.area, equals('Facultad'));
      });

      test('tolera valores null y claves ausentes', () {
        final conNulls = <String, dynamic>{
          'idPersona': null,
          'codigoSolapin': null,
          'solapin': null,
          'nombreCompleto': null,
          'area': null,
        };
        final sinClaves = <String, dynamic>{};

        for (final map in [conNulls, sinClaves]) {
          final persona = Persona.fromMap(map);

          expect(persona.idPersona, isEmpty);
          expect(persona.codigoSolapin, isEmpty);
          expect(persona.solapin, isEmpty);
          expect(persona.nombreCompleto, isEmpty);
          expect(persona.area, isEmpty);
        }
      });
    });

    group('toMap', () {
      test('el roundtrip conserva todos los campos, incluida la foto', () {
        const original = Persona(
          idPersona: '42',
          codigoSolapin: 'SOL42',
          solapin: '42',
          nombreCompleto: 'Maria Garcia',
          area: 'Facultad',
          categoriaResidente: 2,
          categoriaId: 5,
          ci: '90010112345',
          fotoUrl: '/f/abc/mini/x.jpg?exp=1&sig=2',
        );

        final map = original.toMap();
        final restored = Persona.fromMap(map);

        expect(map['idPersona'], equals('42'));
        expect(map['codigoSolapin'], equals('SOL42'));
        expect(map['solapin'], equals('42'));
        expect(map['nombreCompleto'], equals('Maria Garcia'));
        expect(map['area'], equals('Facultad'));
        expect(map['categoriaResidente'], equals(2));
        expect(map['categoriaId'], equals(5));
        expect(map['ci'], equals('90010112345'));
        expect(restored.idPersona, equals(original.idPersona));
        expect(restored.codigoSolapin, equals(original.codigoSolapin));
        expect(restored.solapin, equals(original.solapin));
        expect(restored.nombreCompleto, equals(original.nombreCompleto));
        expect(restored.area, equals(original.area));
        expect(restored.categoriaResidente, equals(original.categoriaResidente));
        expect(restored.categoriaId, equals(original.categoriaId));
        expect(restored.ci, equals(original.ci));
        expect(restored.fotoUrl, equals(original.fotoUrl));
      });
    });
  });
}
