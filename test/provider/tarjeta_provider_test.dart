import 'package:dio/dio.dart';
import 'package:escaner_1/data/services/tarjeta_cache_service.dart';
import 'package:escaner_1/domain/entities/persona.dart';
import 'package:escaner_1/domain/entities/tarjeta.dart';
import 'package:escaner_1/domain/repositories/tarjeta_repository.dart';
import 'package:escaner_1/presentation/providers/tarjeta_provider.dart';
import 'package:flutter_test/flutter_test.dart';

/// Repositorio de tarjetas en memoria: la caché es la lista que se le pasa.
class _FakeTarjetaRepository implements TarjetaRepository {
  _FakeTarjetaRepository({this.cache = const [], this.fallaAlSincronizar = false});

  List<Tarjeta> cache;
  final bool fallaAlSincronizar;
  int sincronizaciones = 0;

  @override
  Future<List<Tarjeta>> getAllTarjetas({bool forceRefresh = false}) async =>
      cache;

  @override
  Future<bool> hasCache() async => cache.isNotEmpty;

  @override
  Future<void> clearSession() async {}

  @override
  Future<Tarjeta?> findByCodigo(String codigo) async {
    final clave = codigo.trim().toLowerCase();
    for (final tarjeta in cache) {
      if (tarjeta.codigo.toLowerCase() == clave) return tarjeta;
    }
    return null;
  }

  @override
  Future<TarjetaSyncResult> syncTarjetas({
    TarjetaSyncProgressCallback? onProgress,
    CancelToken? cancelToken,
  }) async {
    sincronizaciones++;
    if (fallaAlSincronizar) {
      throw Exception('sin conexión');
    }
    onProgress?.call(
      paginaActual: 1,
      totalPaginas: 1,
      recibidos: cache.length,
    );
    return TarjetaSyncResult(
      tarjetas: cache,
      totalCount: cache.length,
      totalPages: 1,
      syncedAt: DateTime(2026, 11, 26, 10, 30),
    );
  }
}

class _FakeTarjetaCache extends TarjetaCacheService {
  _FakeTarjetaCache([this.meta]);

  final TarjetaSyncMeta? meta;

  @override
  Future<TarjetaSyncMeta?> loadMeta() async => meta;
}

Tarjeta tarjeta({
  String codigo = 'TAE0DDBJX20',
  String estado = 'Con Acceso',
  String tipo = 'Nuevo Ingreso',
  String personaId = '0fa9dce430598b4a2d26fb6e9ce1320a',
  String personaTipo = 'persona',
  String nombre = 'Raynel Jesús Rodríguez Solórzano',
  String? ci = '06091769049',
  DateTime? vence,
}) {
  return Tarjeta(
    id: 1623,
    codigo: codigo,
    numeroSerie: '000001',
    estadoNombre: estado,
    tipoNombre: tipo,
    personaAsignadaId: personaId,
    personaAsignadaTipo: personaTipo,
    personaAsignadaNombre: nombre,
    personaAsignadaCi: ci,
    fechaFinConfiguracion: vence ?? DateTime(2026, 10, 25),
  );
}

void main() {
  Persona persona({
    String id = '0fa9dce430598b4a2d26fb6e9ce1320a',
    String solapin = 'E524755',
    String? ci = '06091769049',
  }) {
    return Persona(
      idPersona: id,
      codigoSolapin: 'E1178000',
      solapin: solapin,
      nombreCompleto: 'Raynel Jesús Rodríguez Solórzano',
      ci: ci,
    );
  }

  group('TarjetaProvider', () {
    test('la caché se indexa por código sin distinguir mayúsculas', () async {
      final provider = TarjetaProvider(
        repository: _FakeTarjetaRepository(cache: [tarjeta()]),
        cacheService: _FakeTarjetaCache(
          TarjetaSyncMeta(
            lastSync: DateTime(2026, 11, 20, 9, 15),
            totalCount: 1,
          ),
        ),
      );
      addTearDown(provider.dispose);

      await provider.loadFromCache();

      expect(provider.hasTarjetas, isTrue);
      expect(provider.totalCount, 1);
      expect(provider.status, TarjetaListStatus.lista);
      expect(provider.lastSync, DateTime(2026, 11, 20, 9, 15));
      expect(provider.findByCodigo('tae0ddbjx20'), isNotNull);
      expect(provider.findByCodigo('TAE0DDBJX20'), isNotNull);
      expect(provider.findByCodigo('NOEXISTE'), isNull);
    });

    test('sin caché queda vacío y no inventa tarjetas', () async {
      final provider = TarjetaProvider(
        repository: _FakeTarjetaRepository(),
        cacheService: _FakeTarjetaCache(),
      );
      addTearDown(provider.dispose);

      await provider.loadFromCache();

      expect(provider.hasTarjetas, isFalse);
      expect(provider.status, TarjetaListStatus.vacia);
    });

    test('la sincronización guarda el catálogo y la fecha', () async {
      final provider = TarjetaProvider(
        repository: _FakeTarjetaRepository(
          cache: [tarjeta(), tarjeta(codigo: 'TAA836LSO4B')],
        ),
        cacheService: _FakeTarjetaCache(),
      );
      addTearDown(provider.dispose);

      final ok = await provider.syncTarjetas();

      expect(ok, isTrue);
      expect(provider.totalCount, 2);
      expect(provider.lastSync, DateTime(2026, 11, 26, 10, 30));
      expect(provider.findByCodigo('TAA836LSO4B'), isNotNull);
    });

    test('si la descarga falla se conserva el catálogo anterior', () async {
      final provider = TarjetaProvider(
        repository: _FakeTarjetaRepository(
          cache: [tarjeta()],
          fallaAlSincronizar: true,
        ),
        cacheService: _FakeTarjetaCache(),
      );
      addTearDown(provider.dispose);
      await provider.loadFromCache();

      final ok = await provider.syncTarjetas();

      expect(ok, isFalse);
      expect(provider.error, isNotNull);
      // El catálogo que ya estaba sigue sirviendo para escanear.
      expect(provider.findByCodigo('TAE0DDBJX20'), isNotNull);
    });
  });

  group('TarjetaProvider.resolver', () {
    late TarjetaProvider provider;

    setUp(() async {
      provider = TarjetaProvider(
        repository: _FakeTarjetaRepository(
          cache: [
            tarjeta(),
            tarjeta(
              codigo: 'TAA836LSO4B',
              personaId: '595',
              personaTipo: 'torpedo',
              nombre: 'Laura Llovet Santos',
              ci: '00102979858',
            ),
          ],
        ),
        cacheService: _FakeTarjetaCache(),
      );
      await provider.loadFromCache();
    });

    tearDown(() => provider.dispose());

    test('un código que no es de ninguna tarjeta devuelve null', () {
      expect(provider.resolver('E524755'), isNull);
    });

    test('la tarjeta de tipo persona se vincula por id del catálogo', () {
      final raynel = persona();
      final escaneada = provider.resolver(
        'TAE0DDBJX20',
        personaPorId: (id) => id == raynel.idPersona ? raynel : null,
      );

      expect(escaneada, isNotNull);
      expect(escaneada!.tarjeta.codigo, 'TAE0DDBJX20');
      expect(escaneada.persona?.idPersona, raynel.idPersona);
    });

    // Los ids de los torpedos viven en otra tabla: no existen en el catálogo
    // de personas, así que el único puente es la CI.
    test('la tarjeta de un torpedo se vincula por CI', () {
      final laura = persona(
        id: '8b1c219fbd20bdd3b527334cbb7047df',
        solapin: 'T172004',
        ci: '00102979858',
      );
      final escaneada = provider.resolver(
        'TAA836LSO4B',
        personaPorId: (_) => null,
        personaPorCi: (ci) => ci == laura.ci ? laura : null,
      );

      expect(escaneada!.persona?.solapin, 'T172004');
    });

    test('sin persona en el catálogo la tarjeta se resuelve igual', () {
      final escaneada = provider.resolver(
        'TAA836LSO4B',
        personaPorId: (_) => null,
        personaPorCi: (_) => null,
      );

      expect(escaneada, isNotNull);
      expect(escaneada!.persona, isNull);
      expect(escaneada.tarjeta.personaAsignadaNombre, 'Laura Llovet Santos');
    });
  });
}
