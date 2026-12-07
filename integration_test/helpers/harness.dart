import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:excel_community/excel_community.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:escaner_1/app.dart';
import 'package:escaner_1/core/errors/app_exception.dart';
import 'package:escaner_1/data/datasources/auth_api_datasource.dart';
import 'package:escaner_1/data/services/api_client.dart';
import 'package:escaner_1/data/services/auth_token_storage.dart';
import 'package:escaner_1/data/services/categoria_cache_service.dart';
import 'package:escaner_1/data/services/export_target.dart';
import 'package:escaner_1/data/services/excel_service.dart';
import 'package:escaner_1/data/services/scan_record_store.dart';
import 'package:escaner_1/domain/entities/categoria.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/persona.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';
import 'package:escaner_1/domain/repositories/persona_repository.dart';
import 'package:escaner_1/presentation/pages/home_page.dart';
import 'package:escaner_1/presentation/providers/auth_provider.dart';
import 'package:escaner_1/presentation/providers/evento_provider.dart';
import 'package:escaner_1/presentation/providers/persona_provider.dart';
import 'package:escaner_1/presentation/providers/plan_provider.dart';
import 'package:escaner_1/presentation/providers/puerta_provider.dart';
import 'package:escaner_1/presentation/providers/scan_provider.dart';
import 'package:escaner_1/presentation/providers/settings_provider.dart';
import 'package:escaner_1/presentation/providers/update_monitor.dart';

/// Personas del catálogo de prueba.
const Persona ana = Persona(
  idPersona: '1',
  codigoSolapin: 'ABC001',
  solapin: 'S001',
  nombreCompleto: 'Ana Pérez',
  area: 'Docencia',
  categoriaResidente: 1,
  categoriaId: 2,
  ci: '90010112345',
);

const Persona luis = Persona(
  idPersona: '2',
  codigoSolapin: 'ABC002',
  solapin: 'S002',
  nombreCompleto: 'Luis Gómez',
  area: 'Servicios',
  categoriaResidente: 2,
  categoriaId: 1,
);

const Persona carmen = Persona(
  idPersona: '3',
  codigoSolapin: 'ABC003',
  solapin: 'S003',
  nombreCompleto: 'Carmen Díaz',
  area: 'Cocina',
  categoriaResidente: 2,
  categoriaId: 2,
);

const List<Persona> catalogoBase = [ana, luis, carmen];

const List<Categoria> _categorias = [
  Categoria(id: 1, nombre: 'estudiante'),
  Categoria(id: 2, nombre: 'trabajador'),
];

/// Códigos que el escáner falso puede entregar. Incluye uno inválido (`XX`)
/// y uno válido fuera del catálogo (`ABC999`).
const List<String> codigosEscaner = ['ABC001', 'ABC002', 'ABC003', 'ABC999', 'XX'];

/// Almacén de escaneos en memoria: reemplaza el almacenamiento seguro del
/// dispositivo y permite inspeccionar lo persistido.
class MemoryScanRecordStore implements ScanRecordStore {
  MemoryScanRecordStore([List<ScanRecord> inicial = const []])
    : records = List<ScanRecord>.of(inicial);

  List<ScanRecord> records;
  int saves = 0;

  @override
  Future<List<ScanRecord>> load() async => List<ScanRecord>.of(records);

  @override
  Future<bool> save(List<ScanRecord> records) async {
    this.records = List<ScanRecord>.of(records);
    saves++;
    return true;
  }

  @override
  Future<bool> clear() async {
    records = [];
    return true;
  }
}

/// Repositorio de personas falso: sirve el catálogo en memoria y devuelve un
/// catálogo distinto al sincronizar, sin tocar la red ni el disco.
class FakePersonaRepository implements PersonaRepository {
  FakePersonaRepository({
    List<Persona> inicial = const [],
    List<Persona>? catalogoSync,
  }) : personas = List<Persona>.of(inicial),
       _catalogoSync = catalogoSync;

  List<Persona> personas;
  final List<Persona>? _catalogoSync;
  int syncCalls = 0;

  @override
  Future<List<Persona>> getAllPersonas({bool forceRefresh = false}) async =>
      List<Persona>.of(personas);

  @override
  Future<PersonaSyncResult> syncPersonas({
    SyncProgressCallback? onProgress,
    CancelToken? cancelToken,
  }) async {
    syncCalls++;
    final nuevas = List<Persona>.of(_catalogoSync ?? personas);
    onProgress?.call(
      paginaActual: 1,
      totalPaginas: 1,
      recibidos: nuevas.length,
    );
    personas = nuevas;
    return PersonaSyncResult(
      personas: List<Persona>.of(nuevas),
      totalCount: nuevas.length,
      totalPages: 1,
      syncedAt: DateTime.now(),
    );
  }

  @override
  Future<Persona?> findByCodigoSolapin(String codigo) async =>
      _buscar(codigo, porCodigo: true);

  @override
  Future<Persona?> findBySolapin(String solapin) async =>
      _buscar(solapin, porCodigo: false);

  @override
  Future<bool> hasCache() async => false;

  @override
  Future<void> clearSession() async {}

  Persona? _buscar(String valor, {required bool porCodigo}) {
    final buscado = valor.toLowerCase();
    for (final persona in personas) {
      final candidato = porCodigo
          ? persona.codigoSolapin
          : persona.solapin;
      if (candidato.toLowerCase() == buscado) return persona;
    }
    return null;
  }
}

class FakeCategoriaCacheService extends CategoriaCacheService {
  FakeCategoriaCacheService(this.categorias);

  final List<Categoria> categorias;

  @override
  Future<List<Categoria>> loadCache() async => categorias;
}

/// Almacenamiento de tokens en memoria: el arranque de la app no toca el
/// almacenamiento seguro real.
class MemoryAuthTokenStorage extends AuthTokenStorage {
  String? accessToken;
  String? refreshToken;
  String? username;
  DateTime? expiresAt;

  @override
  Future<void> init() async {}

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    required int expiresInSeconds,
    String? username,
    Map<String, dynamic>? userData,
  }) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
    expiresAt = DateTime.now().add(Duration(seconds: expiresInSeconds));
    if (username != null && username.isNotEmpty) this.username = username;
  }

  @override
  Future<String?> getAccessToken() async => accessToken;

  @override
  Future<String?> getRefreshToken() async => refreshToken;

  @override
  Future<String?> getUsername() async => username;

  @override
  Future<Map<String, dynamic>?> getUserData() async => null;

  @override
  Future<bool> isTokenValid() async {
    final expira = expiresAt;
    if (expira == null) return false;
    return DateTime.now().isBefore(expira.subtract(const Duration(minutes: 1)));
  }

  @override
  Future<void> saveUsername(String username) async {
    this.username = username;
  }

  @override
  Future<void> clear() async {
    accessToken = null;
    refreshToken = null;
    username = null;
    expiresAt = null;
  }
}

/// API de autenticación falsa: el login nunca sale a la red.
class FakeAuthApiDatasource extends AuthApiDatasource {
  FakeAuthApiDatasource(MemoryAuthTokenStorage storage, {this.loginError})
    : _storage = storage,
      super(ApiClient(), storage);

  final MemoryAuthTokenStorage _storage;
  AppException? loginError;
  int loginCalls = 0;

  @override
  Future<AuthTokens> login(
    String username,
    String password, {
    CancelToken? cancelToken,
  }) async {
    loginCalls++;
    final error = loginError;
    if (error != null) throw error;

    final tokens = AuthTokens(
      accessToken: 'access-prueba',
      refreshToken: 'refresh-prueba',
      expiresIn: 3600,
      tokenType: 'Bearer',
      user: {'username': username},
    );
    await _storage.saveTokens(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
      expiresInSeconds: tokens.expiresIn,
      username: username,
      userData: tokens.user,
    );
    return tokens;
  }

  @override
  Future<bool> verifyToken(String accessToken) async => true;

  @override
  Future<AuthTokens> refreshToken() async {
    final tokens = AuthTokens(
      accessToken: 'access-prueba',
      refreshToken: 'refresh-prueba',
      expiresIn: 3600,
      tokenType: 'Bearer',
      user: {'username': _storage.username},
    );
    await _storage.saveTokens(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
      expiresInSeconds: tokens.expiresIn,
      username: _storage.username,
    );
    return tokens;
  }
}

/// Settings sin audio ni vibración: cuenta los avisos y conserva la lógica
/// real del filtro.
class FakeSettingsProvider extends SettingsProvider {
  int scanFeedbacks = 0;
  int errorFeedbacks = 0;

  @override
  Future<void> triggerScanFeedback() async {
    scanFeedbacks++;
  }

  @override
  Future<void> playErrorFeedback() async {
    errorFeedbacks++;
  }
}

/// Destino de exportación que se queda con los bytes en memoria: no escribe
/// archivos ni abre la hoja de compartir.
class RecordingExportTarget implements ExportTarget {
  Uint8List? bytes;
  String? fileName;
  String? sharedPath;
  String? sharedMimeType;
  String? sharedText;

  void reset() {
    bytes = null;
    fileName = null;
    sharedPath = null;
    sharedMimeType = null;
    sharedText = null;
  }

  @override
  Future<String?> save(Uint8List bytes, String fileName) async {
    this.bytes = bytes;
    this.fileName = fileName;
    return '/memoria/$fileName';
  }

  @override
  Future<void> share(
    String filePath, {
    required String mimeType,
    required String text,
  }) async {
    sharedPath = filePath;
    sharedMimeType = mimeType;
    sharedText = text;
  }
}

/// Arma la app real con providers falsos y un escáner sin cámara.
class AppHarness {
  AppHarness._({
    required this.store,
    required this.repository,
    required this.tokenStorage,
    required this.authApi,
    required this.settings,
    required this.exportTarget,
    required this.now,
  }) {
    eventoProvider = EventoProvider(now: () => now);
    puertaProvider = PuertaProvider();
    planProvider = PlanProvider();
    personaProvider = PersonaProvider(
      repository: repository,
      categoriaCacheService: FakeCategoriaCacheService(_categorias),
    );
    scanProvider = ScanProvider(store: store);
    authProvider = AuthProvider(authApi: authApi, tokenStorage: tokenStorage);
  }

  final MemoryScanRecordStore store;
  final FakePersonaRepository repository;
  final MemoryAuthTokenStorage tokenStorage;
  final FakeAuthApiDatasource authApi;
  final FakeSettingsProvider settings;
  final RecordingExportTarget exportTarget;
  final DateTime now;

  late final EventoProvider eventoProvider;
  late final PuertaProvider puertaProvider;
  late final PlanProvider planProvider;
  late final PersonaProvider personaProvider;
  late final ScanProvider scanProvider;
  late final AuthProvider authProvider;

  static Future<AppHarness> create({
    List<Persona>? catalogo,
    List<Persona>? catalogoSync,
    List<ScanRecord>? records,
    MemoryScanRecordStore? store,
    DateTime? now,
    bool seleccionarPuerta = true,
    bool conPlan = true,
  }) async {
    SharedPreferences.setMockInitialValues({});

    final momento = now ?? _hoyAlMediodia();
    final almacen = store ?? MemoryScanRecordStore(records ?? const []);
    final repo = FakePersonaRepository(
      inicial: catalogo ?? catalogoBase,
      catalogoSync: catalogoSync,
    );
    final tokens = MemoryAuthTokenStorage();
    final harness = AppHarness._(
      store: almacen,
      repository: repo,
      tokenStorage: tokens,
      authApi: FakeAuthApiDatasource(tokens),
      settings: FakeSettingsProvider(),
      exportTarget: RecordingExportTarget(),
      now: momento,
    );

    await harness.settings.init();
    await harness.eventoProvider.init();
    await harness.puertaProvider.init();
    await harness.planProvider.init();
    await harness.scanProvider.init();
    await harness.personaProvider.loadFromCache();

    if (seleccionarPuerta) harness.puertaProvider.seleccionarPuerta('111');

    final evento = harness.eventoProvider.eventoActual;
    if (conPlan && evento != null) {
      await harness.planProvider.definirPlan(evento, momento, 100);
    }

    // `AuthProvider` inicia solo en el constructor. Se espera sin inventar
    // tiempos: el arranque con almacenamiento vacío termina enseguida.
    var intentos = 0;
    while (harness.authProvider.isInitializing && intentos < 500) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
      intentos++;
    }
    // Deja correr el guardado que dispara la poda automática al arrancar.
    await Future<void>.delayed(Duration.zero);
    return harness;
  }

  static DateTime _hoyAlMediodia() {
    final ahora = DateTime.now();
    return DateTime(ahora.year, ahora.month, ahora.day, 12);
  }

  List<SingleChildWidget> get providers => [
    ChangeNotifierProvider<ScanProvider>.value(value: scanProvider),
    ChangeNotifierProvider<SettingsProvider>.value(value: settings),
    ChangeNotifierProvider<EventoProvider>.value(value: eventoProvider),
    ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
    ChangeNotifierProvider<PersonaProvider>.value(value: personaProvider),
    ChangeNotifierProvider<PuertaProvider>.value(value: puertaProvider),
    ChangeNotifierProvider<PlanProvider>.value(value: planProvider),
    Provider<ExportTarget>.value(value: exportTarget),
    // Sin `start()`: el harness no consulta el servidor de actualizaciones.
    ChangeNotifierProvider<UpdateMonitor>(create: (_) => UpdateMonitor()),
  ];

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      App(
        providers: providers,
        home: HomePage(scannerBuilder: _buildScanner),
      ),
    );
    await esperar(tester, find.byKey(const ValueKey('nav_cajero')));
  }

  Widget _buildScanner(
    BuildContext context, {
    required void Function(String) onSolapineScanned,
    required bool enabled,
    Widget? blockedContent,
  }) {
    final botones = <Widget>[
      for (final codigo in codigosEscaner)
        TextButton(
          key: ValueKey('scan_$codigo'),
          onPressed: enabled ? () => onSolapineScanned(codigo) : null,
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 32),
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          child: Text(codigo),
        ),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(spacing: 4, children: botones),
        ?blockedContent,
      ],
    );
  }

  /// Bombea frames reales hasta que [finder] encuentre algo.
  Future<void> esperar(
    WidgetTester tester,
    Finder finder, {
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final limite = DateTime.now().add(timeout);
    while (finder.evaluate().isEmpty) {
      if (DateTime.now().isAfter(limite)) {
        throw TestFailure('No apareció: $finder');
      }
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Bombea frames reales hasta que [condicion] se cumpla.
  Future<void> esperarQue(
    WidgetTester tester,
    bool Function() condicion, {
    Duration timeout = const Duration(seconds: 20),
    String descripcion = 'la condición',
  }) async {
    final limite = DateTime.now().add(timeout);
    while (!condicion()) {
      if (DateTime.now().isAfter(limite)) {
        throw TestFailure('No se cumplió: $descripcion');
      }
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Toca el botón del escáner falso y deja correr el flujo.
  Future<void> escanear(WidgetTester tester, String codigo) async {
    final boton = find.byKey(ValueKey('scan_$codigo'));
    await esperar(tester, boton);
    await tester.tap(boton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  /// Abre el FAB manual, escribe el código, elige el motivo y agrega.
  Future<void> agregarManual(
    WidgetTester tester,
    String codigo, {
    String motivo = 'Autorizo',
  }) async {
    await tester.tap(find.byKey(const ValueKey('fab_manual')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('manual_codigo')),
      codigo,
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('manual_motivo')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(motivo).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('manual_agregar')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> irA(WidgetTester tester, String navKey) async {
    await tester.tap(find.byKey(ValueKey(navKey)));
    await tester.pumpAndSettle();
  }

  /// Abre la sesión desde el menú de cuenta de Configuración.
  Future<void> abrirLoginDesdeMenu(WidgetTester tester) async {
    await irA(tester, 'nav_configuracion');
    await tester.tap(find.byKey(const ValueKey('session_avatar_menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('session_login_item')));
    await tester.pumpAndSettle();
  }

  Future<void> llenarLogin(
    WidgetTester tester, {
    String usuario = 'operador',
    String password = 'clave1234',
  }) async {
    await tester.enterText(
      find.byKey(const ValueKey('login_usuario')),
      usuario,
    );
    await tester.enterText(
      find.byKey(const ValueKey('login_password')),
      password,
    );
    await tester.tap(find.byKey(const ValueKey('login_submit')));
    await tester.pump();
  }

  /// Exporta desde Reporte y espera a que el destino reciba el archivo.
  Future<void> exportar(
    WidgetTester tester, {
    required bool pdf,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    await tester.tap(find.byKey(const ValueKey('fab_exportar')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(
        ValueKey(pdf ? 'export_pdf_option' : 'export_excel_option'),
      ),
    );
    await tester.pump();

    final limite = DateTime.now().add(timeout);
    while (exportTarget.bytes == null) {
      if (DateTime.now().isAfter(limite)) {
        throw TestFailure('La exportación no generó archivo');
      }
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> cerrarSesion(WidgetTester tester) async {
    await irA(tester, 'nav_configuracion');
    await tester.tap(find.byKey(const ValueKey('session_avatar_menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('session_logout_item')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('logout_dialog_confirm')));
    await tester.pumpAndSettle();
  }
}

/// Registro armado a mano para casos de persistencia y reporte.
ScanRecord crearRecord(
  Persona persona, {
  required DateTime timestamp,
  Evento evento = Evento.almuerzo,
  String puerta = '111',
  ScanStatus status = ScanStatus.reserved,
  CanalIngreso canal = CanalIngreso.escaneado,
  String? motivo,
  List<EventoScan>? eventosExtra,
}) {
  final intento = EventoScan(
    evento: evento,
    timestamp: timestamp,
    puerta: puerta,
    status: status,
    canal: canal,
    motivo: motivo,
  );
  return ScanRecord(
    id: 'record-${persona.idPersona}',
    code: persona.codigoSolapin,
    type: ScanType.solapine,
    scannedAt: timestamp,
    personaId: persona.idPersona,
    personaSolapine: persona.solapin,
    personaNombre: persona.nombreCompleto,
    personaArea: persona.area,
    personaCi: persona.ci,
    categoriaResidente: persona.categoriaResidente,
    eventos: [intento, ...?eventosExtra],
    status: status,
  );
}

/// Texto plano de una celda del Excel exportado.
String textoCelda(Data? celda) => celda?.value?.toString() ?? '';

/// Filas del primer libro del Excel exportado, sin la cabecera.
List<List<Data?>> filasExportadas(Uint8List bytes) {
  final excel = Excel.decodeBytes(bytes);
  final hoja = excel.tables.values.first;
  return hoja.rows;
}

/// Encabezados esperados del export de la lista de accesos.
List<String> get encabezadosEsperados => ExcelService.headers;
