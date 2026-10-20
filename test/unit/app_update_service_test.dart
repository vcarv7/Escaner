import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/data/services/app_update_service.dart';

void main() {
  group('archivoParaAbis', () {
    final files = {
      'armeabi-v7a': 'siga-armeabi-v7a.apk',
      'arm64-v8a': 'siga-arm64-v8a.apk',
    };

    test('elige la primera ABI del teléfono que el servidor publica', () {
      // 64-bit: gana arm64 aunque el orden del mapa sea otro.
      expect(
        archivoParaAbis(['arm64-v8a', 'armeabi-v7a', 'armeabi'], files),
        'siga-arm64-v8a.apk',
      );
      // 32-bit (ZTE/Redmi): solo tiene v7a.
      expect(
        archivoParaAbis(['armeabi-v7a', 'armeabi'], files),
        'siga-armeabi-v7a.apk',
      );
    });

    test('respeta el orden de preferencia del sistema', () {
      expect(
        archivoParaAbis(
          ['x86_64', 'arm64-v8a', 'armeabi-v7a'],
          {'arm64-v8a': 'a.apk', 'armeabi-v7a': 'b.apk'},
        ),
        'a.apk',
      );
    });

    test('sin coincidencia devuelve null', () {
      expect(archivoParaAbis(['x86_64'], files), isNull);
      expect(archivoParaAbis(const [], files), isNull);
      expect(archivoParaAbis(['armeabi-v7a'], const {}), isNull);
    });
  });
}
