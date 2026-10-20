import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/data/services/app_update_service.dart';

void main() {
  group('archivoParaAbis', () {
    // Códigos REALES de un build split: Flutter suma offsets por ABI.
    const v7a = UpdateApk(file: 'siga-armeabi-v7a.apk', versionCode: 1105);
    const arm64 = UpdateApk(file: 'siga-arm64-v8a.apk', versionCode: 2105);
    final files = {'armeabi-v7a': v7a, 'arm64-v8a': arm64};

    test('elige la primera ABI del teléfono que el servidor publica', () {
      // 64-bit: gana arm64 aunque el orden del mapa sea otro.
      final apk64 = archivoParaAbis(['arm64-v8a', 'armeabi-v7a', 'armeabi'], files);
      expect(apk64?.file, 'siga-arm64-v8a.apk');
      expect(apk64?.versionCode, 2105);

      // 32-bit (ZTE/Redmi): solo tiene v7a, con su código real (1105).
      final apk32 = archivoParaAbis(['armeabi-v7a', 'armeabi'], files);
      expect(apk32?.file, 'siga-armeabi-v7a.apk');
      expect(apk32?.versionCode, 1105);
    });

    test('respeta el orden de preferencia del sistema', () {
      final apk = archivoParaAbis(
        ['x86_64', 'arm64-v8a', 'armeabi-v7a'],
        files,
      );
      expect(apk?.file, 'siga-arm64-v8a.apk');
    });

    test('sin coincidencia devuelve null', () {
      expect(archivoParaAbis(['x86_64'], files), isNull);
      expect(archivoParaAbis(const [], files), isNull);
      expect(archivoParaAbis(['armeabi-v7a'], const {}), isNull);
    });
  });

  group('UpdateManifest.fromJson', () {
    test('lee el mapa de APKs con su versionCode real', () {
      final manifest = UpdateManifest.fromJson({
        'versionCode': 105,
        'versionName': '0.9.8',
        'notes': 'x',
        'files': {
          'armeabi-v7a': {
            'file': 'siga-armeabi-v7a.apk',
            'versionCode': 1105,
          },
          'arm64-v8a': {
            'file': 'siga-arm64-v8a.apk',
            'versionCode': 2105,
          },
          'roto': {'file': '', 'versionCode': 'x'},
        },
      });

      expect(manifest.versionName, '0.9.8');
      expect(manifest.files, hasLength(2));
      expect(manifest.files['armeabi-v7a']?.versionCode, 1105);
      expect(manifest.files['arm64-v8a']?.file, 'siga-arm64-v8a.apk');
    });
  });
}
