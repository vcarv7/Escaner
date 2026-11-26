import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/core/constants/app_constants.dart';
import 'package:escaner_1/core/utils/validation_utils.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';

void main() {
  group('ValidationUtils', () {
    group('isValidSolapine', () {
      test('acepta longitudes de 5 a 15 con al menos un dígito', () {
        const validos = [
          'ABC12', // 5
          'ABC1234567', // 10
          'ABC123456789012', // 15
          '12345',
          'AbC12',
        ];

        for (final codigo in validos) {
          expect(
            ValidationUtils.isValidSolapine(codigo),
            isTrue,
            reason: 'debería aceptar "$codigo"',
          );
        }
      });

      test('rechaza vacío, longitudes fuera de rango y códigos sin dígitos',
          () {
        const invalidos = [
          '',
          'AB12', // menos de 5
          'ABC1234567890123', // más de 15
          'ABCDE', // sin dígitos: no es un solapín
        ];

        for (final codigo in invalidos) {
          expect(
            ValidationUtils.isValidSolapine(codigo),
            isFalse,
            reason: 'debería rechazar "$codigo"',
          );
        }
      });
    });

    group('esCodigoTarjeta', () {
      test('acepta TA + 9 alfanuméricos', () {
        const validas = [
          'TAE0DDBJX20',
          'TAA836LSO4B',
          'TA22UTWFV6N',
          'tae0ddbjx20', // el escaneo normaliza a mayúsculas
        ];

        for (final codigo in validas) {
          expect(
            ValidationUtils.esCodigoTarjeta(codigo),
            isTrue,
            reason: 'debería aceptar "$codigo"',
          );
        }
      });

      test('rechaza códigos de otra forma', () {
        const invalidas = [
          '',
          'ABCDEF', // puras letras: no es un código de tarjeta real
          'TAE0DDBJX2', // 10 caracteres
          'TAE0DDBJX200', // 12 caracteres
          'TAE0DDBJX-0', // guion
          'XE0DDBJX200', // sin el prefijo
          'E524755', // solapín público
          'T1120224', // codigoSolapin: empieza por T, no por TA
        ];

        for (final codigo in invalidas) {
          expect(
            ValidationUtils.esCodigoTarjeta(codigo),
            isFalse,
            reason: 'debería rechazar "$codigo"',
          );
        }
      });
    });

    group('isValidCode', () {
      test('acepta solapines y tarjetas válidas y rechaza el resto', () {
        expect(ValidationUtils.isValidCode('ABC12'), isTrue);
        expect(ValidationUtils.isValidCode('E524755'), isTrue);
        expect(ValidationUtils.isValidCode('TAE0DDBJX20'), isTrue);
        expect(ValidationUtils.isValidCode('ABCDEF'), isFalse);
        expect(ValidationUtils.isValidCode('AB'), isFalse);
        expect(ValidationUtils.isValidCode(''), isFalse);
        expect(ValidationUtils.isValidCode('ABC1234567890123'), isFalse);
      });
    });

    group('detectType', () {
      test('reconoce la tarjeta por el prefijo TA y cae a solapín', () {
        expect(
          ValidationUtils.detectType('TAE0DDBJX20'),
          equals(ScanType.tarjeta),
        );
        expect(ValidationUtils.detectType('ABC123'), equals(ScanType.solapine));
        expect(ValidationUtils.detectType('AB'), equals(ScanType.solapine));
        // Antes un código de puras letras se clasificaba como tarjeta; ahora la
        // forma real de una tarjeta es TA + 9 alfanuméricos.
        expect(ValidationUtils.detectType('ABCDEF'), equals(ScanType.solapine));
      });
    });

    group('validateCode', () {
      test('devuelve null para códigos válidos y el mensaje unificado para inválidos',
          () {
        expect(ValidationUtils.validateCode('ABC12'), isNull);
        expect(ValidationUtils.validateCode('ABCDEF'), isNull);

        for (final codigo in ['', 'AB', 'ABC1234567890123']) {
          expect(
            ValidationUtils.validateCode(codigo),
            equals(AppConstants.solapinInvalidoMensaje),
            reason: 'debería rechazar "$codigo" con el mensaje unificado',
          );
        }

        expect(AppConstants.solapinInvalidoMensaje, contains('Solapín'));
        expect(
          AppConstants.solapinInvalidoMensaje,
          isNot(contains('Solapin ')),
        );
      });
    });

    group('minLength and maxLength', () {
      test('minLength y maxLength coinciden con las constantes de la app',
          () {
        expect(ValidationUtils.minLength, equals(5));
        expect(ValidationUtils.maxLength, equals(15));
        expect(ValidationUtils.minLength, equals(AppConstants.minCodeLength));
        expect(ValidationUtils.maxLength, equals(AppConstants.maxCodeLength));
      });
    });
  });
}
