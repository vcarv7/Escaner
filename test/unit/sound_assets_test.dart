import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/presentation/providers/settings_provider.dart';

/// Guard de los audios del feedback: los archivos referenciados por el código
/// deben existir y ser mp3. Un sonido renombrado o borrado dejaba el aviso de
/// error solo con el beep del sistema, sin que nadie lo notara.
void main() {
  const assets = [
    SettingsProvider.scanSoundAsset,
    SettingsProvider.errorSoundAsset,
  ];

  test('los sonidos del feedback existen y no están vacíos', () {
    for (final asset in assets) {
      final file = File('assets/$asset');
      expect(file.existsSync(), isTrue, reason: 'Falta assets/$asset');
      expect(file.lengthSync(), greaterThan(0),
          reason: 'assets/$asset está vacío');
    }
  });

  test('los sonidos son mp3 (ID3 o sync MPEG)', () {
    for (final asset in assets) {
      final bytes = File('assets/$asset').readAsBytesSync();
      final esId3 = bytes.length > 3 &&
          bytes[0] == 0x49 &&
          bytes[1] == 0x44 &&
          bytes[2] == 0x33;
      final esSyncMpeg = bytes.length > 1 &&
          bytes[0] == 0xFF &&
          (bytes[1] & 0xE0) == 0xE0;
      expect(esId3 || esSyncMpeg, isTrue,
          reason: 'assets/$asset no parece un mp3');
    }
  });
}
