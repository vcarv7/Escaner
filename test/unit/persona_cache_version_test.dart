import 'package:flutter_test/flutter_test.dart';

import 'package:escaner_1/data/services/persona_cache_service.dart';

/// El catálogo en disco guarda la versión del esquema con el que se escribió.
///
/// Si la app sube la versión (porque ahora guarda un dato nuevo de la
/// persona, como el CI), el catálogo que hay en el teléfono queda viejo y la
/// app avisa que hay que sincronizar. El catálogo NO se invalida: el que hay
/// en disco sigue sirviendo para escanear.
void main() {
  final ahora = DateTime(2026, 11, 12, 8, 30);

  group('SyncMeta', () {
    test('un meta sin versión es un catálogo viejo', () {
      final meta = SyncMeta.fromJson({
        'lastSync': ahora.toIso8601String(),
        'totalCount': 11999,
      });

      // Sin versión no se puede saber qué datos le faltan: se dan por
      // perdidos, que es lo que obliga a sincronizar.
      expect(meta.version, 1);
      expect(meta.version < PersonaCacheService.versionActual, isTrue);
    });

    test('un meta con la versión actual está al día', () {
      final meta = SyncMeta.fromJson({
        'lastSync': ahora.toIso8601String(),
        'totalCount': 11999,
        'version': PersonaCacheService.versionActual,
      });

      expect(meta.version, PersonaCacheService.versionActual);
    });

    test('el meta se guarda con la versión actual', () {
      final meta = SyncMeta(lastSync: ahora, totalCount: 11999);

      expect(meta.toJson()['version'], PersonaCacheService.versionActual);
      // Y el round-trip lo conserva.
      final leido = SyncMeta.fromJson(meta.toJson());
      expect(leido.version, PersonaCacheService.versionActual);
    });
  });
}
