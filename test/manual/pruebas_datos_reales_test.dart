// Prueba manual contra el backend de preview con datos REALES.
//
// No corre en CI: sin `SIGA_USER` / `SIGA_PASS` en el entorno se salta sola.
//
// Uso:
//   $env:SIGA_USER='...'; $env:SIGA_PASS='...'
//   flutter test --no-pub test/manual/pruebas_datos_reales_test.dart
//
// Descarga 10 tarjetas, 10 solapines (personas), el nomenclador de categorías y
// la persona asignada a cada tarjeta; arma 10 escaneos `reserved` (5 tarjetas +
// 5 solapines) más un denegado de control, y verifica el PDF oficial y la lista
// de accesos. Los artefactos quedan en `build/pruebas_reales/`.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:escaner_1/data/services/excel_service.dart';
import 'package:escaner_1/data/services/hoja_torpedo_builder.dart';
import 'package:escaner_1/data/services/pdf_service.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/hoja_torpedo.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';

const String _basePorDefecto = 'https://alimentacion-preview.din.uci.cu';
const String _caLocal = 'assets/certs/ca_corporativa.pem';
const String _carpetaSalida = 'build/pruebas_reales';
const int _cuantos = 10;
const int _poolPersonas = 100;

void main() {
  stdout.encoding = utf8;

  final usuario = Platform.environment['SIGA_USER'];
  final clave = Platform.environment['SIGA_PASS'];
  final base = Platform.environment['SIGA_BASE'] ?? _basePorDefecto;
  final faltaCredenciales =
      (usuario == null || usuario.trim().isEmpty) ||
      (clave == null || clave.trim().isEmpty);

  test('datos reales: 10 tarjetas + 10 solapines + 10 escaneos', () async {
    final cliente = _clienteConCaLocal();
    addTearDown(cliente.close);

    final token = await _login(cliente, base, usuario!, clave!);

    final tarjetas = await _getLista(
      cliente,
      '$base/api/v1/cajero/tarjeta-alimentacion/?page_size=$_cuantos',
      token,
    );
    final personas = await _getLista(
      cliente,
      '$base/api/v1/base/personas/?page_size=$_poolPersonas',
      token,
    );
    final categorias = await _getLista(
      cliente,
      '$base/api/v1/base/categorias/?page_size=200',
      token,
    );

    final nombreCategoriaPorId = {
      for (final c in categorias) _texto(c['id']): _texto(c['nombre']),
    };
    final personasPorId = {for (final p in personas) _texto(p['id']): p};

    _imprimir(
      'Descargado: ${tarjetas.length} tarjetas del catálogo, '
      '${personas.length} personas, '
      '${categorias.length} categorías del nomenclador',
    );

    // El endpoint de personas no filtra por id, así que la persona asignada a
    // cada tarjeta se busca por nombre y se confirma por CI. Sirve para que la
    // fila de la tarjeta no caiga siempre en T.Ext.
    final personaAsignadaPorId = <String, Map<String, dynamic>>{};
    final categoriaDeTarjeta = <String, String?>{};
    for (final tarjeta in tarjetas.take(5)) {
      final persona = await _buscarPersonaAsignada(
        cliente,
        base,
        token,
        tarjeta,
      );
      if (persona == null) continue;
      final personaId = _texto(tarjeta['personaAsignadaId']);
      personaAsignadaPorId[personaId] = persona;
      categoriaDeTarjeta[personaId] =
          nombreCategoriaPorId[_texto(persona['categoria'])];
    }

    String? categoriaNombreDe(String? personaId) {
      final directa = personasPorId[personaId ?? ''];
      if (directa != null) {
        return nombreCategoriaPorId[_texto(directa['categoria'])];
      }
      return categoriaDeTarjeta[personaId ?? ''];
    }

    // Solapines: sin colisión con las personas de las tarjetas (el modelo
    // deduplica una fila por persona y día) y con credencial completa.
    final idsDeTarjetas = {
      for (final t in tarjetas.take(5)) _texto(t['personaAsignadaId']),
    };
    bool sirve(Map<String, dynamic> p) =>
        !idsDeTarjetas.contains(_texto(p['id'])) &&
        _texto(p['solapin']).isNotEmpty &&
        _texto(p['codigoSolapin']).isNotEmpty;

    // Una persona por categoría distinta primero, para que el PDF muestre las
    // columnas del modelo y no diez filas T.Ext.
    final porCategoria = <String, Map<String, dynamic>>{};
    for (final persona in personas.where(sirve)) {
      porCategoria.putIfAbsent(_texto(persona['categoria']), () => persona);
    }
    final personasParaSolapin = <Map<String, dynamic>>[];
    for (final persona in porCategoria.values) {
      if (personasParaSolapin.length >= 5) break;
      personasParaSolapin.add(persona);
    }
    for (final persona in personas.where(sirve)) {
      if (personasParaSolapin.length >= 5) break;
      if (personasParaSolapin.contains(persona)) continue;
      personasParaSolapin.add(persona);
    }
    expect(
      personasParaSolapin,
      hasLength(5),
      reason: 'hacen falta 5 personas con solapín y sin colisión',
    );

    // Los 10 escaneos reservados: 5 tarjetas y 5 solapines, alternados.
    final timestamp = DateTime.now();
    final escaneos = <ScanRecord>[];
    for (var i = 0; i < 5; i++) {
      escaneos.add(
        _recordDeTarjeta(
          tarjetas[i],
          id: 'tarjeta-$i',
          timestamp: timestamp,
          personaAsignada:
              personaAsignadaPorId[_texto(tarjetas[i]['personaAsignadaId'])],
        ),
      );
      escaneos.add(
        _recordDePersona(
          personasParaSolapin[i],
          id: 'solapin-$i',
          timestamp: timestamp,
        ),
      );
    }

    // Control: una tarjeta distinta que se deniega, no debe sumar.
    final denegado = _recordDeTarjeta(
      tarjetas[5],
      id: 'denegado',
      timestamp: timestamp,
      personaAsignada:
          personaAsignadaPorId[_texto(tarjetas[5]['personaAsignadaId'])],
      status: ScanStatus.denied,
    );

    final hojas = HojaTorpedoBuilder.build(
      records: escaneos,
      categoriaNombreDe: categoriaNombreDe,
    );
    expect(hojas, hasLength(1), reason: 'mismo día, evento y puerta');
    final hoja = hojas.single;
    expect(hoja.filas, hasLength(10));
    expect(hoja.total, 10);

    // Cada tarjeta entra con su nombre asignado y su número como credencial.
    for (final tarjeta in tarjetas.take(5)) {
      final codigo = _texto(tarjeta['codigo']);
      final fila = hoja.filas.where((f) => f.solapin == codigo);
      expect(fila, hasLength(1), reason: 'la tarjeta $codigo debe estar una vez');
      expect(fila.single.nombre, _texto(tarjeta['personaAsignadaNombre']));
    }

    // El nomenclador tiene que estar resolviendo: los 5 solapines salen del
    // catálogo descargado y las tarjetas se resolvieron por búsqueda.
    final resueltas = escaneos
        .where((r) => categoriaNombreDe(r.personaId) != null)
        .length;
    expect(
      resueltas,
      greaterThanOrEqualTo(5),
      reason: 'los solapines vienen del catálogo y deben traer categoría',
    );

    // El denegado no suma.
    final conDenegado = HojaTorpedoBuilder.build(
      records: [...escaneos, denegado],
      categoriaNombreDe: categoriaNombreDe,
    );
    expect(conDenegado.single.total, 10);
    expect(
      conDenegado.single.filas.map((f) => f.solapin),
      isNot(contains(_texto(tarjetas[5]['codigo']))),
    );

    // Solo tarjetas: antes de la corrección este caso no generaba PDF.
    final soloTarjetas = escaneos.where((r) => r.esTarjeta).toList();
    expect(soloTarjetas, hasLength(5));
    final hojasSoloTarjetas = HojaTorpedoBuilder.build(
      records: soloTarjetas,
      categoriaNombreDe: categoriaNombreDe,
    );
    expect(hojasSoloTarjetas.single.filas, hasLength(5));

    // Excel: los 10 accesos y el denegado, una fila por intento.
    final filasExcel = ExcelService.buildRows([...escaneos, denegado]);
    expect(filasExcel, hasLength(11));
    expect(filasExcel.every((f) => f.length == 13), isTrue);
    final filaTarjeta = filasExcel.firstWhere(
      (f) => f[1] == _texto(tarjetas[0]['codigo']),
    );
    expect(filaTarjeta[0], _texto(tarjetas[0]['personaAsignadaNombre']));
    expect(filaTarjeta[9], 'Acceso');
    expect(filaTarjeta[11], 'Tarjeta');
    expect(filaTarjeta[12], _texto(tarjetas[0]['tipoTarjetaNombre']));

    // Artefactos para revisión visual.
    final carpeta = Directory(_carpetaSalida)..createSync(recursive: true);
    final pdf = await PdfService.generatePdfBytes(hojas: hojas, cajero: usuario);
    final pdfTarjetas = await PdfService.generatePdfBytes(
      hojas: hojasSoloTarjetas,
      cajero: usuario,
    );
    final xlsx = await ExcelService.generateExcelBytes([...escaneos, denegado]);

    expect(pdf.sublist(0, 4), [0x25, 0x50, 0x44, 0x46]); // %PDF
    expect(xlsx, isNotNull);
    File('${carpeta.path}/reporte.pdf').writeAsBytesSync(pdf);
    File('${carpeta.path}/solo-tarjetas.pdf').writeAsBytesSync(pdfTarjetas);
    File('${carpeta.path}/reporte.xlsx').writeAsBytesSync(xlsx!);

    _reporte(
      hoja: hoja,
      escaneos: escaneos,
      denegado: denegado,
      totalTarjetas: tarjetas.length,
      totalPersonas: personas.length,
      tarjetasConPersona: personaAsignadaPorId.length,
      categoriaNombreDe: categoriaNombreDe,
      carpeta: carpeta,
    );
  }, skip: faltaCredenciales);
}

HttpClient _clienteConCaLocal() {
  final contexto = SecurityContext(withTrustedRoots: true);
  final ca = File(_caLocal);
  if (ca.existsSync()) {
    contexto.setTrustedCertificatesBytes(ca.readAsBytesSync());
  }
  return HttpClient(context: contexto)
    // Esta red sale por un proxy local que no llega al preview: el test va
    // directo, igual que la app (que no lee el proxy del entorno).
    ..findProxy = ((_) => 'DIRECT')
    ..connectionTimeout = const Duration(seconds: 30);
}

Future<String> _login(
  HttpClient cliente,
  String base,
  String usuario,
  String clave,
) async {
  final (status, cuerpo) = await _pedir(
    cliente,
    Uri.parse('$base/api/v1/auth/token/'),
    body: {'username': usuario, 'password': clave},
  );
  if (status != 200) {
    fail('Login HTTP $status: ${_recortar(cuerpo)}');
  }
  final json = jsonDecode(cuerpo) as Map<String, dynamic>;
  return json['access'] as String;
}

Future<List<Map<String, dynamic>>> _getLista(
  HttpClient cliente,
  String url,
  String token,
) async {
  final (status, cuerpo) = await _pedir(cliente, Uri.parse(url), token: token);
  if (status != 200) {
    fail('GET $url -> HTTP $status: ${_recortar(cuerpo)}');
  }
  final json = jsonDecode(cuerpo);
  final resultados = json is Map<String, dynamic> ? json['results'] : json;
  return [
    for (final item in resultados as List) item as Map<String, dynamic>,
  ];
}

Future<Map<String, dynamic>?> _buscarPersonaAsignada(
  HttpClient cliente,
  String base,
  String token,
  Map<String, dynamic> tarjeta,
) async {
  final nombre = _texto(tarjeta['personaAsignadaNombre']);
  if (nombre.isEmpty) return null;
  final ci = _texto(tarjeta['personaAsignadaCi']);
  final url =
      '$base/api/v1/base/personas/?page_size=10&search='
      '${Uri.encodeQueryComponent(nombre)}';
  final candidatos = await _getLista(cliente, url, token);
  for (final persona in candidatos) {
    if (ci.isNotEmpty && _texto(persona['ci']) == ci) return persona;
  }
  for (final persona in candidatos) {
    if (_texto(persona['nombreCompleto']) == nombre) return persona;
  }
  return null;
}

Future<(int, String)> _pedir(
  HttpClient cliente,
  Uri uri, {
  String? token,
  Map<String, dynamic>? body,
}) async {
  final request = await cliente.openUrl(body == null ? 'GET' : 'POST', uri);
  if (token != null) {
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
  }
  if (body != null) {
    final bytes = utf8.encode(jsonEncode(body));
    request.headers.contentType = ContentType.json;
    request.contentLength = bytes.length;
    request.add(bytes);
  }
  final response = await request.close();
  final texto = await response.transform(utf8.decoder).join();
  return (response.statusCode, texto);
}

ScanRecord _recordDeTarjeta(
  Map<String, dynamic> tarjeta, {
  required String id,
  required DateTime timestamp,
  Map<String, dynamic>? personaAsignada,
  ScanStatus status = ScanStatus.reserved,
}) {
  final codigo = _texto(tarjeta['codigo']);
  final personaId = _texto(tarjeta['personaAsignadaId']);
  // La app guarda la residencia de la persona asignada cuando el catálogo la
  // resuelve; acá se usa la de la persona encontrada por búsqueda.
  return ScanRecord(
    id: id,
    code: codigo,
    type: ScanType.tarjeta,
    scannedAt: timestamp,
    personaId: personaId,
    personaNombre: _texto(tarjeta['personaAsignadaNombre']),
    personaSolapine: codigo,
    personaArea: _texto(tarjeta['personaAsignadaEstructura']),
    personaCi: _texto(tarjeta['personaAsignadaCi']),
    categoriaResidente: _entero(personaAsignada?['categoriaResidente']),
    tarjetaId: _texto(tarjeta['id']),
    tarjetaEstado: _texto(tarjeta['estadoTarjetaNombre']),
    tarjetaTipo: _texto(tarjeta['tipoTarjetaNombre']),
    tarjetaVence: DateTime.tryParse(
      _texto(tarjeta['fechaFinConfiguracion']),
    ),
    eventos: [_intento(timestamp, status)],
    status: status,
  );
}

ScanRecord _recordDePersona(
  Map<String, dynamic> persona, {
  required String id,
  required DateTime timestamp,
}) {
  return ScanRecord(
    id: id,
    code: _texto(persona['codigoSolapin']),
    type: ScanType.solapine,
    scannedAt: timestamp,
    personaId: _texto(persona['id']),
    personaNombre: _texto(persona['nombreCompleto']),
    personaSolapine: _texto(persona['solapin']),
    personaArea: _texto(persona['nombreEstructura']),
    personaCi: _texto(persona['ci']),
    categoriaResidente: _entero(persona['categoriaResidente']),
    eventos: [_intento(timestamp, ScanStatus.reserved)],
    status: ScanStatus.reserved,
  );
}

EventoScan _intento(DateTime timestamp, ScanStatus status) => EventoScan(
  evento: Evento.desayuno,
  timestamp: timestamp,
  puerta: '111',
  status: status,
  canal: CanalIngreso.escaneado,
);

void _reporte({
  required HojaTorpedo hoja,
  required List<ScanRecord> escaneos,
  required ScanRecord denegado,
  required int totalTarjetas,
  required int totalPersonas,
  required int tarjetasConPersona,
  required String? Function(String?) categoriaNombreDe,
  required Directory carpeta,
}) {
  final resueltas = escaneos
      .where((r) => categoriaNombreDe(r.personaId) != null)
      .length;
  _imprimir('');
  _imprimir('=== Datos reales del preview ===');
  _imprimir('Catálogo usado: $totalTarjetas tarjetas, $totalPersonas personas');
  _imprimir(
    'Persona asignada de las tarjetas resuelta por búsqueda: '
    '$tarjetasConPersona/5',
  );
  _imprimir(
    'Hoja: ${hoja.fecha.day}/${hoja.fecha.month}/${hoja.fecha.year} · '
    '${hoja.evento.displayName} · puerta ${hoja.puerta} · '
    '${hoja.complejo}/${hoja.comedor}',
  );
  _imprimir('Filas: ${hoja.filas.length} · total del pie: ${hoja.total}');
  _imprimir('Filas con categoría del nomenclador: $resueltas/${escaneos.length}');
  for (final categoria in TipoCategoria.values) {
    _imprimir('  ${categoria.etiqueta}: ${hoja.conteo(categoria)}');
  }
  _imprimir('');
  _imprimir('#  credencial         nombre              categoría');
  for (var i = 0; i < hoja.filas.length; i++) {
    final fila = hoja.filas[i];
    _imprimir(
      '${(i + 1).toString().padLeft(2)}  '
      '${_enmascararCodigo(fila.solapin ?? '').padRight(18)} '
      '${_enmascararNombre(fila.nombre).padRight(19)} ${fila.categoria.etiqueta}',
    );
  }
  _imprimir('');
  _imprimir(
    'Denegado de control: ${_enmascararCodigo(denegado.code)} '
    '(fuera del PDF, dentro del Excel)',
  );
  _imprimir(
    'Escaneos reservados: ${escaneos.length} '
    '(${escaneos.where((r) => r.esTarjeta).length} tarjetas, '
    '${escaneos.where((r) => !r.esTarjeta).length} solapines)',
  );
  _imprimir('');
  _imprimir('Artefactos en ${carpeta.path}/:');
  for (final archivo in carpeta.listSync().whereType<File>()) {
    _imprimir(
      '  ${archivo.uri.pathSegments.last}: '
      '${(archivo.lengthSync() / 1024).toStringAsFixed(1)} KB',
    );
  }
}

String _enmascararNombre(String nombre) {
  final partes = nombre.trim().split(RegExp(r'\s+'));
  if (partes.length <= 1) return nombre;
  return '${partes.first} ${partes[1].substring(0, 1)}.';
}

String _enmascararCodigo(String codigo) {
  if (codigo.length <= 8) return codigo;
  return '${codigo.substring(0, 8)}…';
}

String _texto(Object? valor) => valor?.toString() ?? '';

int? _entero(Object? valor) {
  if (valor is int) return valor;
  if (valor is num) return valor.toInt();
  return int.tryParse(valor?.toString() ?? '');
}

String _recortar(String texto) =>
    texto.length <= 160 ? texto : '${texto.substring(0, 160)}…';

void _imprimir(String linea) => stdout.writeln(linea);
