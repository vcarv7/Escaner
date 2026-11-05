import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/constants/api_constants.dart';
import 'tls/tls_trust_io.dart';

/// Resultado de guardar en disco las fotos de una sincronización.
///
/// [fallidas] son las personas cuya foto no se pudo descargar; se reintentan
/// en la siguiente sincronización. [guardadas] es lo que queda disponible
/// sin conexión.
class FotoPrefetchResult {
  final int total;
  final int descargadas;
  final int saltadas;
  final int fallidas;
  final bool cancelado;

  const FotoPrefetchResult({
    required this.total,
    required this.descargadas,
    required this.saltadas,
    required this.fallidas,
    required this.cancelado,
  });

  int get guardadas => total > fallidas ? total - fallidas : 0;
}

typedef FotoDownloader = Future<Uint8List?> Function(String url);

/// Guarda las fotos mini de las personas en el teléfono para uso sin conexión.
///
/// Cada foto se guarda por `personaId` (`<soporte>/fotos/<id>.img`), junto a
/// un manifiesto con la versión descargada. La URL firmada solo se usa al
/// sincronizar: al escanear se lee el archivo, así que la caducidad de la URL
/// no afecta al uso offline. Las fotos sobreviven reinicios y actualizaciones;
/// solo se pierden al desinstalar o borrar los datos de la app.
class FotoPersonaService {
  static final FotoPersonaService _instancia = FotoPersonaService._();

  factory FotoPersonaService() => _instancia;

  FotoPersonaService._()
    : _directorioOverride = null,
      _descargadorOverride = null;

  /// Constructor para tests: permite inyectar un directorio temporal y un
  /// descargador simulado. Si no se inyecta descargador, usa la descarga real
  /// (útil para probarla contra un servidor HTTP local).
  @visibleForTesting
  FotoPersonaService.forTesting({
    required Future<Directory> Function() directorio,
    FotoDownloader? descargador,
  }) : _directorioOverride = directorio,
       _descargadorOverride = descargador;

  final Future<Directory> Function()? _directorioOverride;
  final FotoDownloader? _descargadorOverride;

  static const int _maxDescargasParalelas = 6;
  static const int _maxBytesFoto = 2 * 1024 * 1024;
  static const int _maxMemoria = 40;
  static const String _nombreManifiesto = 'manifest.json';

  final Map<String, Uint8List> _memoria = {};
  Map<String, String>? _manifiesto;
  Future<Directory>? _directorioCache;
  HttpClient? _clienteCompartido;

  /// URL absoluta de la foto, o null si no hay. Las relativas se resuelven
  /// contra [ApiConstants.baseUrl].
  static String? resolverUrl(String? fotoUrl) {
    if (fotoUrl == null || fotoUrl.trim().isEmpty) return null;
    final texto = fotoUrl.trim();
    final uri = Uri.tryParse(texto);
    if (uri == null) return null;
    if (uri.hasScheme) return texto;
    return Uri.parse(ApiConstants.baseUrl).resolveUri(uri).toString();
  }

  /// Lee la foto ya guardada en el teléfono. No usa red: si no está, devuelve
  /// null y la UI muestra las iniciales.
  Future<Uint8List?> cargarOffline(String? personaId) async {
    final id = (personaId ?? '').trim();
    if (id.isEmpty) return null;
    final enMemoria = _memoria[id];
    if (enMemoria != null) return enMemoria;
    try {
      final directorio = await _directorio();
      final archivo = File(
        '${directorio.path}${Platform.pathSeparator}${_nombreArchivo(id)}.img',
      );
      if (!await archivo.exists()) return null;
      final bytes = await archivo.readAsBytes();
      if (bytes.isEmpty) return null;
      _guardarEnMemoria(id, bytes);
      return bytes;
    } catch (_) {
      return null;
    }
  }

  /// Descarga y guarda en disco las fotos que falten o hayan cambiado.
  ///
  /// [fotosPorPersona] mapea `personaId -> fotoUrl` de las personas activas
  /// del último sync. Se saltan las que ya tienen la misma versión en disco.
  /// [onProgress] recibe (procesadas, total, fallidas) y está limitado a un
  /// aviso cada 200 ms para no saturar la UI. Si [isCancelled] devuelve true,
  /// se corta lo antes posible y lo ya descargado queda guardado.
  Future<FotoPrefetchResult> prefetch(
    Map<String, String> fotosPorPersona, {
    void Function(int procesadas, int total, int fallidas)? onProgress,
    bool Function()? isCancelled,
  }) async {
    final entradas = <MapEntry<String, String>>[];
    for (final entrada in fotosPorPersona.entries) {
      final id = entrada.key.trim();
      final url = resolverUrl(entrada.value);
      if (id.isEmpty || url == null) continue;
      entradas.add(MapEntry(id, url));
    }
    final total = entradas.length;
    if (total == 0) {
      return const FotoPrefetchResult(
        total: 0,
        descargadas: 0,
        saltadas: 0,
        fallidas: 0,
        cancelado: false,
      );
    }

    final directorio = await _directorio();
    final manifiesto = await _cargarManifiesto(directorio);
    final descargador = _descargadorOverride ?? _descargarRed;

    var procesadas = 0;
    var descargadas = 0;
    var saltadas = 0;
    var fallidas = 0;
    var cancelado = false;
    var siguiente = 0;
    var ultimoAviso = DateTime.fromMillisecondsSinceEpoch(0);

    void avisar({bool forzar = false}) {
      if (onProgress == null) return;
      final ahora = DateTime.now();
      if (!forzar && ahora.difference(ultimoAviso).inMilliseconds < 200) {
        return;
      }
      ultimoAviso = ahora;
      onProgress(procesadas, total, fallidas);
    }

    Future<void> trabajador() async {
      while (true) {
        if (isCancelled?.call() == true) {
          cancelado = true;
          return;
        }
        final indice = siguiente;
        if (indice >= entradas.length) return;
        siguiente = indice + 1;

        final entrada = entradas[indice];
        final version = _version(entrada.value);
        final archivo = File(
          '${directorio.path}${Platform.pathSeparator}'
          '${_nombreArchivo(entrada.key)}.img',
        );
        var guardada = false;
        try {
          if (manifiesto[entrada.key] == version && await archivo.exists()) {
            saltadas++;
            guardada = true;
          } else {
            final bytes = await descargador(entrada.value);
            if (bytes != null &&
                bytes.isNotEmpty &&
                bytes.length <= _maxBytesFoto) {
              final temporal = File('${archivo.path}.tmp');
              await temporal.writeAsBytes(bytes, flush: true);
              try {
                await temporal.rename(archivo.path);
              } catch (_) {
                if (await archivo.exists()) await archivo.delete();
                await temporal.rename(archivo.path);
              }
              manifiesto[entrada.key] = version;
              descargadas++;
              guardada = true;
            }
          }
        } catch (_) {
          guardada = false;
        }
        if (!guardada) fallidas++;
        procesadas++;
        avisar();
      }
    }

    try {
      await Future.wait(
        List<Future<void>>.generate(
          _maxDescargasParalelas,
          (_) => trabajador(),
        ),
      );
    } finally {
      if (!cancelado) {
        await _limpiarHuerfanos(
          directorio,
          manifiesto,
          entradas.map((e) => e.key).toSet(),
        );
      }
      await _guardarManifiesto(directorio);
    }

    avisar(forzar: true);
    return FotoPrefetchResult(
      total: total,
      descargadas: descargadas,
      saltadas: saltadas,
      fallidas: fallidas,
      cancelado: cancelado,
    );
  }

  Future<Directory> _directorio() {
    final override = _directorioOverride;
    if (override != null) return override();
    return _directorioCache ??= _crearDirectorio();
  }

  static Future<Directory> _crearDirectorio() async {
    final soporte = await getApplicationSupportDirectory();
    final directorio = Directory(
      '${soporte.path}${Platform.pathSeparator}fotos',
    );
    if (!await directorio.exists()) {
      await directorio.create(recursive: true);
    }
    return directorio;
  }

  Future<File> _archivoManifiesto(Directory directorio) async =>
      File('${directorio.path}${Platform.pathSeparator}$_nombreManifiesto');

  Future<Map<String, String>> _cargarManifiesto(Directory directorio) async {
    final enMemoria = _manifiesto;
    if (enMemoria != null) return enMemoria;

    final archivo = await _archivoManifiesto(directorio);
    Map<String, String> fotos = {};
    if (await archivo.exists()) {
      try {
        final data = json.decode(await archivo.readAsString());
        if (data is Map<String, dynamic>) {
          final crudo = data['fotos'];
          if (crudo is Map<String, dynamic>) {
            fotos = crudo.map(
              (clave, valor) => MapEntry(clave, valor.toString()),
            );
          }
        }
      } catch (_) {
        fotos = {};
      }
    } else {
      // Primera vez con este formato: borrar la caché vieja indexada por URL.
      await _borrarCacheLegado(directorio);
    }
    _manifiesto = fotos;
    return fotos;
  }

  Future<void> _borrarCacheLegado(Directory directorio) async {
    try {
      await for (final entidad in directorio.list()) {
        if (entidad is File && entidad.path.endsWith('.img')) {
          try {
            await entidad.delete();
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  Future<void> _guardarManifiesto(Directory directorio) async {
    final fotos = _manifiesto;
    if (fotos == null) return;
    final archivo = await _archivoManifiesto(directorio);
    final temporal = File('${archivo.path}.tmp');
    try {
      await temporal.writeAsString(
        json.encode({'version': 1, 'fotos': fotos}),
        flush: true,
      );
      try {
        await temporal.rename(archivo.path);
      } catch (_) {
        if (await archivo.exists()) await archivo.delete();
        await temporal.rename(archivo.path);
      }
    } catch (_) {
      try {
        if (await temporal.exists()) await temporal.delete();
      } catch (_) {}
    }
  }

  Future<void> _limpiarHuerfanos(
    Directory directorio,
    Map<String, String> manifiesto,
    Set<String> vigentes,
  ) async {
    final sobrantes = manifiesto.keys
        .where((id) => !vigentes.contains(id))
        .toList(growable: false);
    for (final id in sobrantes) {
      manifiesto.remove(id);
      try {
        final archivo = File(
          '${directorio.path}${Platform.pathSeparator}'
          '${_nombreArchivo(id)}.img',
        );
        if (await archivo.exists()) await archivo.delete();
      } catch (_) {}
    }
  }

  void _guardarEnMemoria(String id, Uint8List bytes) {
    if (_memoria.length >= _maxMemoria && !_memoria.containsKey(id)) {
      _memoria.remove(_memoria.keys.first);
    }
    _memoria[id] = bytes;
  }

  static String _nombreArchivo(String personaId) {
    return personaId.trim().replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
  }

  static String _version(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.path.isEmpty) return url;
    return uri.path;
  }

  Future<Uint8List?> _descargarRed(String url) async {
    for (var intento = 0; intento < 2; intento++) {
      HttpClient? cliente;
      try {
        final uri = Uri.parse(url);
        final hostApi = Uri.parse(ApiConstants.baseUrl).host;
        if (uri.host == hostApi) {
          cliente = _clienteCompartido ??= createTrustedHttpClient(
            useAddressOverride: true,
          );
        } else {
          cliente = createTrustedHttpClient();
        }
        final request = await cliente
            .getUrl(uri)
            .timeout(const Duration(seconds: 20));
        final response = await request.close().timeout(
          const Duration(seconds: 20),
        );
        if (response.statusCode != HttpStatus.ok) {
          await response.drain<void>();
          continue;
        }
        final tipo = response.headers.contentType?.mimeType ?? '';
        final bytes = await consolidateHttpClientResponseBytes(response);
        if (bytes.isEmpty || bytes.length > _maxBytesFoto) continue;
        if (tipo.isNotEmpty && !tipo.startsWith('image/')) continue;
        if (!_pareceImagen(bytes)) continue;
        return bytes;
      } catch (_) {
        // Se reintenta una vez; si vuelve a fallar, la persona queda sin foto.
      } finally {
        if (cliente != null && !identical(cliente, _clienteCompartido)) {
          cliente.close(force: true);
        }
      }
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    return null;
  }

  static bool _pareceImagen(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return true;
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return true;
    }
    if (bytes.length >= 6 &&
        bytes[0] == 0x47 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46) {
      return true;
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return true;
    }
    return false;
  }
}
