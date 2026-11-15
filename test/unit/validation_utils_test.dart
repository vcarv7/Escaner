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
          'ABCDE', // sin dígitos: eso es una tarjeta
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

    group('isValidTarjeta', () {
      test('acepta solo letras entre 5 y 15 caracteres', () {
        const validas = ['ABCDE', 'ABCDEF', 'ABCDEFGHIJKLMNO'];

        for (final codigo in validas) {
          expect(
            ValidationUtils.isValidTarjeta(codigo),
            isTrue,
            reason: 'debería aceptar "$codigo"',
          );
        }
      });

      test('rechaza números, vacío y longitudes fuera de rango', () {
        const invalidas = [
          '',
          'ABC12',
          'ABCD',
          'ABCDEFGHIJKLMNOP',
          'A',
        ];

        for (final codigo in invalidas) {
          expect(
            ValidationUtils.isValidTarjeta(codigo),
            isFalse,
            reason: 'debería rechazar "$codigo"',
          );
        }
      });
    });

    group('isValidCode', () {
      test('acepta solapines y tarjetas válidas y rechaza el resto', () {
        expect(ValidationUtils.isValidCode('ABC12'), isTrue);
        expect(ValidationUtils.isValidCode('ABCDEF'), isTrue);
        expect(ValidationUtils.isValidCode('AB'), isFalse);
        expect(ValidationUtils.isValidCode(''), isFalse);
        expect(ValidationUtils.isValidCode('ABC1234567890123'), isFalse);
      });
    });

    group('detectType', () {
      test('distingue tarjeta de solapín y usa solapín como fallback', () {
        expect(ValidationUtils.detectType('ABCDEF'), equals(ScanType.tarjeta));
        expect(ValidationUtils.detectType('ABC123'), equals(ScanType.solapine));
        expect(ValidationUtils.detectType('AB'), equals(ScanType.solapine));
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
