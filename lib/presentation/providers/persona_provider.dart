import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
import '../../domain/entities/categoria.dart';
import '../../domain/entities/persona.dart';
import '../../domain/repositories/persona_repository.dart';
import '../../data/repositories/persona_repository_impl.dart';
import '../../data/datasources/categoria_api_datasource.dart';
import '../../data/datasources/persona_api_datasource.dart';
import '../../data/services/categoria_cache_service.dart';
import '../../data/services/persona_cache_service.dart';
import '../../data/services/foto_persona_service.dart';
import '../../data/services/api_client.dart';
import '../../core/errors/app_exception.dart';

/// Estado del catálogo local de personas. La UI lo necesita para distinguir
/// "todavía no sé" de "no hay" de "falló", que son tres situaciones con
/// mensajes y acciones distintas.
enum PersonaListStatus { cargando, lista, vacia, error }

class PersonaProvider extends ChangeNotifier {
  final PersonaRepository _repository;
  final PersonaCacheService _cacheService;
  final CategoriaCacheService _categoriaCache;
  final FotoPersonaService _fotoService;

  List<Persona> _personas = [];
  Map<String, Persona> _byCodigoSolapin = {};
  Map<String, Persona> _bySolapin = {};
  Map<String, Persona> _byId = {};
  Map<String, Persona> _byCi = {};

  /// Nomenclador de categorías por id. Sin esto el PDF oficial no puede
  /// clasificar: la persona solo trae el id de su categoría.
  Map<int, Categoria> _categoriasPorId = {};
  bool _isLoading = false;
  bool _isSyncing = false;
  bool _isCancelling = false;
  bool _syncWasCancelled = false;
  String? _error;
  DateTime? _lastSync;
  int _totalCount = 0;
  PersonaListStatus _status = PersonaListStatus.cargando;

  /// true si el catálogo en disco es de una versión anterior a la que usa la
  /// app: le falta el CI de la persona, así que la edad de la card no sale
  /// hasta que el operador sincroniza.
  bool _catalogoDesactualizado = false;

  // Progreso de la sincronización en curso. `syncProgress == null`
  // significa "conectando" (página 1 aún sin responder, total desconocido).
  double? _syncProgress;
  int _syncPaginaActual = 0;
  int _syncTotalPaginas = 0;
  int _syncRecibidos = 0;

  // Fase de fotos de la MISMA sincronización: no hay un segundo botón ni una
  // segunda operación, solo cambia el detalle que muestra la barra única.
  bool _syncFaseFotos = false;
  int _syncFotosTotal = 0;
  int _syncFotosProcesadas = 0;
  int _syncFotosFallidas = 0;

  /// Registros del último sync descartados por venir sin código válido.
  /// Solo informativo para la UI; en carga desde disco se desconoce (0).
  int _syncDescartados = 0;
  Duration _syncElapsed = Duration.zero;
  DateTime? _syncStartedAt;
  CancelToken? _syncCancelToken;
  Timer? _elapsedTimer;

  List<Persona> get personas => List.unmodifiable(_personas);
  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  bool get isCancelling => _isCancelling;
  bool get syncWasCancelled => _syncWasCancelled;
  String? get error => _error;
  DateTime? get lastSync => _lastSync;
  int get totalCount => _totalCount;
  bool get hasPersonas => _personas.isNotEmpty;

  /// El catálogo de disco no tiene los datos que la app usa: hay que
  /// sincronizar. El catálogo NO se invalida (sigue sirviendo para escanear),
  /// solo se avisa.
  bool get catalogoDesactualizado => _catalogoDesactualizado;
  PersonaListStatus get status => _status;
  double? get syncProgress => _syncProgress;
  int get syncPaginaActual => _syncPaginaActual;
  int get syncTotalPaginas => _syncTotalPaginas;
  int get syncRecibidos => _syncRecibidos;
  int get syncDescartados => _syncDescartados;
  Duration get syncElapsed => _syncElapsed;
  bool get syncFaseFotos => _syncFaseFotos;
  int get syncFotosTotal => _syncFotosTotal;
  int get syncFotosProcesadas => _syncFotosProcesadas;
  int get syncFotosFallidas => _syncFotosFallidas;

  /// Fotos disponibles sin conexión tras el sync (total menos fallidas).
  int get syncFotosGuardadas => _syncFotosTotal > _syncFotosFallidas
      ? _syncFotosTotal - _syncFotosFallidas
      : 0;

  /// Progreso único de la sincronización: la primera mitad son las personas y
  /// la segunda sus fotos. Nunca retrocede, para que no parezca un segundo
  /// proceso.
  double? get syncProgressGlobal {
    if (_syncFaseFotos) {
      final avance = _syncFotosTotal <= 0
          ? 1.0
          : _syncFotosProcesadas / _syncFotosTotal;
      return (0.5 + 0.5 * avance).clamp(0.0, 1.0);
    }
    final paginas = _syncProgress;
    return paginas == null ? null : (paginas * 0.5).clamp(0.0, 1.0);
  }

  /// Escanear contra una lista vacía marca a todo el mundo como inactivo
  /// (ver `ScanProvider.processScan`), así que la UI debe bloquearlo en vez
  /// de dejar que el operador registre decisiones de acceso equivocadas.
  bool get puedeEscanear => _personas.isNotEmpty;

  PersonaProvider({
    PersonaRepository? repository,
    PersonaCacheService? cacheService,
    CategoriaCacheService? categoriaCacheService,
    FotoPersonaService? fotoService,
  }) : _repository =
           repository ??
           PersonaRepositoryImpl(
             PersonaApiDatasource(ApiClient()),
             PersonaCacheService(),
             categoriaDatasource: CategoriaApiDatasource(ApiClient()),
             categoriaCache: CategoriaCacheService(),
           ),
       _cacheService = cacheService ?? PersonaCacheService(),
       _categoriaCache = categoriaCacheService ?? CategoriaCacheService(),
       _fotoService = fotoService ?? FotoPersonaService();

  Future<void> init() async {
    if (_personas.isNotEmpty) return;
    await loadFromCache();
  }

  Future<void> loadFromCache() async {
    _isLoading = true;
    _error = null;
    _status = PersonaListStatus.cargando;
    // Lo descartado por el último sync se desconoce al leer disco.
    _syncDescartados = 0;
    notifyListeners();

    try {
      _personas = await _repository.getAllPersonas();
      _buildIndexes(_personas);
      await _cargarCategorias();
      _totalCount = _personas.length;
      final hasCache = await _repository.hasCache();
      if (hasCache) {
        final meta = await _cacheService.loadMeta();
        _lastSync = meta?.lastSync;
        // Un meta viejo (o sin versión) es un catálogo que no tiene el CI de
        // la persona: la edad no sale hasta que se sincroniza.
        _catalogoDesactualizado =
            meta != null && meta.version < PersonaCacheService.versionActual;
      }
      _status = _personas.isNotEmpty
          ? PersonaListStatus.lista
          : PersonaListStatus.vacia;
    } on AppException catch (e) {
      _error = _mapError(e);
      _status = PersonaListStatus.error;
    } catch (e) {
      _error = _mapError(Exception(e.toString()));
      _status = PersonaListStatus.error;
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> syncPersonas() async {
    if (_isSyncing) return false;

    _isSyncing = true;
    _isCancelling = false;
    _syncWasCancelled = false;
    _error = null;
    _syncProgress = null;
    _syncPaginaActual = 0;
    _syncTotalPaginas = 0;
    _syncRecibidos = 0;
    _syncDescartados = 0;
    _syncFaseFotos = false;
    _syncFotosTotal = 0;
    _syncFotosProcesadas = 0;
    _syncFotosFallidas = 0;
    _syncElapsed = Duration.zero;
    _syncStartedAt = DateTime.now();
    _syncCancelToken = CancelToken();
    notifyListeners();

    _elapsedTimer?.cancel();
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_isSyncing) return;
      final started = _syncStartedAt;
      if (started != null) {
        _syncElapsed = DateTime.now().difference(started);
        notifyListeners();
      }
    });

    try {
      final result = await _repository.syncPersonas(
        cancelToken: _syncCancelToken,
        onProgress:
            ({
              required int paginaActual,
              required int totalPaginas,
              required int recibidos,
            }) {
              _syncPaginaActual = paginaActual;
              _syncTotalPaginas = totalPaginas;
              _syncRecibidos = recibidos;
              _syncProgress = totalPaginas > 0
                  ? (paginaActual / totalPaginas).clamp(0.0, 1.0)
                  : null;
              notifyListeners();
            },
      );
      _personas = result.personas;
      _buildIndexes(_personas);
      // El repositorio acaba de guardar el nomenclador en disco junto con las
      // personas; se relee para que el export lo tenga al día.
      await _cargarCategorias();
      // Lo que ve el operador es lo real en disco, no el `count` del
      // servidor (puede incluir registros sin código que se descartan).
      _totalCount = result.personas.length;
      _syncDescartados = result.descartados;
      _lastSync = result.syncedAt;
      // El catálogo recién bajado es de la versión actual: ya tiene el CI.
      _catalogoDesactualizado = false;
      _status = _personas.isNotEmpty
          ? PersonaListStatus.lista
          : PersonaListStatus.vacia;

      // La foto forma parte de la MISMA sincronización: no hay un segundo
      // botón ni una segunda operación. La barra única avanza primero con las
      // páginas y luego con las fotos; lo descargado queda en disco para usar
      // la app sin conexión durante días o semanas.
      final fotos = <String, String>{
        for (final persona in result.personas)
          if (persona.idPersona.trim().isNotEmpty &&
              (persona.fotoUrl ?? '').trim().isNotEmpty)
            persona.idPersona: persona.fotoUrl!,
      };
      if (fotos.isNotEmpty) {
        if (_isCancelling) {
          _syncWasCancelled = true;
          return false;
        }
        _syncFaseFotos = true;
        _syncFotosTotal = fotos.length;
        _syncFotosProcesadas = 0;
        _syncFotosFallidas = 0;
        notifyListeners();
        try {
          final prefetch = await _fotoService.prefetch(
            fotos,
            onProgress: (procesadas, total, fallidas) {
              _syncFotosProcesadas = procesadas;
              _syncFotosFallidas = fallidas;
              notifyListeners();
            },
            isCancelled: () => _isCancelling,
          );
          _syncFotosProcesadas = prefetch.total;
          _syncFotosFallidas = prefetch.fallidas;
          if (prefetch.cancelado) {
            _syncWasCancelled = true;
            return false;
          }
        } catch (_) {
          // Un fallo guardando fotos no invalida las personas ya descargadas:
          // esas personas quedan con iniciales y se reintentan en el próximo
          // sync.
          _syncFotosFallidas = _syncFotosTotal;
        }
      }
      return true;
    } on AppException catch (e) {
      if (e.type == AppErrorType.requestCancelled) {
        // Cancelación del usuario: no es error, se conserva la lista previa.
        _error = null;
        _syncWasCancelled = true;
        return false;
      }
      _error = _mapError(e);
      if (_personas.isNotEmpty) {
        return false;
      }
      _status = PersonaListStatus.error;
      // Último recurso: disco local. Desde el modo solo-manual
      // `getAllPersonas()` jamás toca red, así que no hay recursión.
      try {
        final cache = await _repository.getAllPersonas();
        if (cache.isNotEmpty) {
          _personas = cache;
          _buildIndexes(_personas);
          _totalCount = cache.length;
          _status = PersonaListStatus.lista;
          return false;
        }
      } catch (_) {}
      return false;
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel) {
        _error = null;
        _syncWasCancelled = true;
        return false;
      }
      _error = _mapError(AppException.fromDioException(e));
      if (_personas.isEmpty) _status = PersonaListStatus.error;
      return false;
    } on TimeoutException catch (e) {
      _error = _mapError(AppException.timeout(e.message));
      if (_personas.isEmpty) _status = PersonaListStatus.error;
      return false;
    } catch (e) {
      _error = _mapError(Exception(e.toString()));
      if (_personas.isEmpty) _status = PersonaListStatus.error;
      return false;
    } finally {
      _elapsedTimer?.cancel();
      _elapsedTimer = null;
      _syncCancelToken = null;
      _isSyncing = false;
      _isCancelling = false;
      notifyListeners();
    }
  }

  /// Cancela la sincronización en curso abortando las peticiones en vuelo.
  ///
  /// La lista previa se conserva intacta y no se marca error: el llamador
  /// debe leer [syncWasCancelled] para mostrar un aviso neutro.
  Future<void> cancelSync() async {
    if (!_isSyncing || _isCancelling) return;
    _isCancelling = true;
    notifyListeners();
    try {
      _syncCancelToken?.cancel('Usuario canceló la sincronización');
    } catch (_) {
      // Cancelar dos veces o con el token ya liberado no es error.
    }
  }

  /// Cierra la sesión SIN tocar el catálogo de personas (memoria ni disco):
  /// solo cancela el sync en vuelo y limpia el estado de sincronización.
  ///
  /// El catálogo es un dataset del dispositivo, no de la sesión: el escaneo
  /// debe seguir funcionando sin conexión aunque el operador cierre sesión sin
  /// querer. Vaciar la memoria lo dejaba sin personas hasta reiniciar la app
  /// (el login exige conexión), con el disco intacto pero inalcanzable.
  ///
  /// No toca `personas_cache.json` (hay test: "NO borra la caché en disco").
  /// Ojo: el caché en disco no está namespacado por usuario, así que esto NO
  /// aísla datos entre usuarios distintos; como la lista de personas no filtra
  /// por usuario, hoy eso no supone una fuga, pero no lo trates como si la
  /// supusiera.
  Future<void> clearSession() async {
    // Si hay una sincronización en vuelo (p. ej. logout desde otra
    // pantalla), abortarla: sin token no tiene sentido y no debe escribir
    // caché después.
    try {
      _syncCancelToken?.cancel('Sesión cerrada');
    } catch (_) {}
    _elapsedTimer?.cancel();
    _elapsedTimer = null;
    _syncCancelToken = null;
    _error = null;
    _isLoading = false;
    _isSyncing = false;
    _isCancelling = false;
    _syncWasCancelled = false;
    _syncProgress = null;
    _syncPaginaActual = 0;
    _syncTotalPaginas = 0;
    _syncRecibidos = 0;
    _syncDescartados = 0;
    _syncFaseFotos = false;
    _syncFotosTotal = 0;
    _syncFotosProcesadas = 0;
    _syncFotosFallidas = 0;
    _syncElapsed = Duration.zero;
    notifyListeners();
    await _repository.clearSession();
  }

  @override
  void dispose() {
    _elapsedTimer?.cancel();
    super.dispose();
  }

  String _mapError(Object error) {
    if (error is AppException) {
      return error.message;
    }
    final msg = error.toString();
    if (msg.toLowerCase().contains('timeout')) {
      return 'Tiempo de espera agotado. Verifica tu conexión.';
    }
    if (msg.toLowerCase().contains('connection') ||
        msg.toLowerCase().contains('socket')) {
      return 'Sin conexión. Verifica tu red.';
    }
    if (msg.contains('401') || msg.toLowerCase().contains('unauthorized')) {
      return 'Sesión expirada. Inicia sesión nuevamente.';
    }
    if (msg.contains('403') || msg.toLowerCase().contains('forbidden')) {
      return 'Acceso denegado.';
    }
    if (msg.contains('500') || msg.toLowerCase().contains('server')) {
      return 'Error del servidor. Intenta más tarde.';
    }
    if (msg.contains('404')) {
      return 'Recurso no encontrado.';
    }
    return 'Error: ${msg.replaceFirst('Exception: ', '')}';
  }

  Persona? findByCodigoSolapin(String codigo) {
    return _byCodigoSolapin[codigo.toLowerCase()];
  }

  Persona? findBySolapin(String solapin) {
    return _bySolapin[solapin.toLowerCase()];
  }

  Persona? findPersona(String code) {
    final lower = code.toLowerCase();
    return _byCodigoSolapin[lower] ?? _bySolapin[lower];
  }

  /// Persona por id del catálogo (el hash que entrega el API).
  ///
  /// Lo usa la resolución de tarjetas: en las tarjetas de tipo `persona` ese
  /// `personaAsignadaId` es exactamente este id.
  Persona? findPersonaPorId(String id) {
    final clave = id.trim();
    if (clave.isEmpty) return null;
    return _byId[clave];
  }

  /// Persona por CI.
  ///
  /// Es el único puente entre una tarjeta de `torpedo` y el catálogo: los ids
  /// de los torpedos viven en otra tabla del backend y no existen acá. Si dos
  /// personas comparten CI (pasa), se devuelve la primera del catálogo.
  Persona? findPersonaPorCi(String ci) {
    final clave = ci.trim();
    if (clave.isEmpty) return null;
    return _byCi[clave];
  }

  /// Nombre de la categoría de una persona (`visitante`, `estudiante`...).
  ///
  /// La hoja oficial clasifica por NOMBRE y no por id: los ids del nomenclador
  /// los edita el admin. Devuelve `null` si la persona no está en el catálogo
  /// o si el nomenclador todavía no se descargó; en ese caso el export
  /// clasifica por residencia.
  String? categoriaNombreDe(String? personaId) {
    final id = _byId[personaId]?.categoriaId;
    if (id == null) return null;
    final nombre = _categoriasPorId[id]?.nombre.trim();
    return (nombre == null || nombre.isEmpty) ? null : nombre;
  }

  /// Relee el nomenclador del disco. Un fallo deja el mapa anterior: es un
  /// catálogo auxiliar, nunca debe tumbar la carga del catálogo de personas.
  Future<void> _cargarCategorias() async {
    try {
      final categorias = await _categoriaCache.loadCache();
      _categoriasPorId = {
        for (final categoria in categorias) categoria.id: categoria,
      };
    } catch (_) {
      // Se conserva el mapa previo.
    }
  }

  void _buildIndexes(List<Persona> personas) {
    _byCodigoSolapin = {};
    _bySolapin = {};
    _byId = {};
    _byCi = {};
    for (final persona in personas) {
      if (persona.codigoSolapin.isNotEmpty) {
        _byCodigoSolapin[persona.codigoSolapin.toLowerCase()] = persona;
      }
      if (persona.solapin.isNotEmpty) {
        _bySolapin[persona.solapin.toLowerCase()] = persona;
      }
      final id = persona.idPersona.trim();
      if (id.isNotEmpty) _byId[id] = persona;
      final ci = persona.ci?.trim() ?? '';
      // La CI no es única en el catálogo (hay personas distintas con la misma
      // CI): se queda la primera que llega y se usa solo como puente para
      // cruzar una tarjeta con su persona.
      if (ci.isNotEmpty) _byCi.putIfAbsent(ci, () => persona);
    }
  }
}
