import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// APK publicada para una arquitectura: archivo y su versionCode **real**
/// (Flutter con split-per-abi agrega un offset por ABI: v7a +1000, arm64
/// +2000, x64 +4000; ese es el que Android reporta como instalado).
class UpdateApk {
  final String file;
  final int versionCode;

  const UpdateApk({required this.file, required this.versionCode});
}

/// Manifiesto que el CI publica como `latest.json` junto a las APKs.
class UpdateManifest {
  final int versionCode;
  final String versionName;

  /// APK por arquitectura: abi → archivo + versionCode real.
  final Map<String, UpdateApk> files;
  final String notes;

  const UpdateManifest({
    required this.versionCode,
    required this.versionName,
    required this.files,
    required this.notes,
  });

  factory UpdateManifest.fromJson(Map<String, dynamic> json) {
    final rawFiles = json['files'];
    final files = <String, UpdateApk>{};
    if (rawFiles is Map) {
      for (final entry in rawFiles.entries) {
        final value = entry.value;
        if (entry.key is String && value is Map) {
          final file = value['file'];
          final code = value['versionCode'];
          if (file is String && file.isNotEmpty && code is num) {
            files[entry.key as String] = UpdateApk(
              file: file,
              versionCode: code.toInt(),
            );
          }
        }
      }
    }
    return UpdateManifest(
      versionCode: (json['versionCode'] as num?)?.toInt() ?? 0,
      versionName: json['versionName'] as String? ?? '',
      files: files,
      notes: json['notes'] as String? ?? '',
    );
  }
}

/// Versión instalada según Android (PackageManager, vía canal nativo).
class InstalledVersion {
  final int versionCode;
  final String versionName;

  const InstalledVersion({
    required this.versionCode,
    required this.versionName,
  });
}

/// Resultado de consultar el servidor de actualizaciones.
class UpdateCheck {
  final UpdateManifest manifest;
  final InstalledVersion installed;

  /// versionCode real de la APK elegida para la ABI del teléfono (incluye el
  /// offset del split: v7a +1000, arm64 +2000, x64 +4000). Es el que Android
  /// reportará al instalar, así que es el que se muestra en el aviso.
  final int versionCode;

  final bool available;
  final String apkUrl;

  const UpdateCheck({
    required this.manifest,
    required this.installed,
    required this.versionCode,
    required this.available,
    required this.apkUrl,
  });
}

/// APK para el dispositivo: la primera ABI que soporta (en su orden de
/// preferencia) y que el manifiesto publica. null si el servidor no tiene
/// ninguna de sus arquitecturas.
UpdateApk? archivoParaAbis(List<String> abis, Map<String, UpdateApk> files) {
  for (final abi in abis) {
    final apk = files[abi];
    if (apk != null) return apk;
  }
  return null;
}

/// Actualizador de la app para la fase de prueba.
///
/// El "servidor" es una PC de la red interna que sirve `latest.json` + las APK
/// (el pipeline del CI deja ahí cada build). La URL por defecto es
/// [serverBaseUrl]; si la IP de la PC cambia por DHCP, se puede corregir desde
/// Ajustes y queda guardada en el teléfono (ver [setBaseUrl]).
///
/// La app consulta sola al abrir y al volver al primer plano (ver
/// `UpdateMonitor`); la búsqueda manual de Ajustes sigue disponible para
/// reintentar en el momento. Al migrar al servidor final solo cambia la
/// constante y se elimina el campo de Ajustes.
class AppUpdateService {
  /// URL oficial del servidor de actualizaciones (fase de prueba: la PC del
  /// CI en la red interna). Es el valor por defecto cuando el teléfono no
  /// tiene una URL guardada.
  static const String serverBaseUrl = 'http://10.8.46.252:8090';

  /// Preferencia donde se guarda la URL corregida a mano en Ajustes.
  static const String _prefsKey = 'update_base_url';

  /// Valida una URL de servidor escrita por el operador.
  ///
  /// Devuelve el mensaje de error, o null si es utilizable.
  static String? validateBaseUrl(String value) {
    final text = value.trim();
    if (text.isEmpty) return 'Escribe la URL del servidor.';
    final uri = Uri.tryParse(text);
    if (uri == null ||
        !(uri.isScheme('http') || uri.isScheme('https')) ||
        uri.host.isEmpty) {
      return 'Debe empezar por http:// o https://';
    }
    return null;
  }

  /// URL efectiva: la guardada en el teléfono o, si no hay, [serverBaseUrl].
  Future<String> getBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = (prefs.getString(_prefsKey) ?? '').trim();
    return saved.isEmpty ? serverBaseUrl : normalizeBaseUrl(saved);
  }

  /// true si el teléfono usa una URL distinta a la oficial.
  Future<bool> isCustomBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = (prefs.getString(_prefsKey) ?? '').trim();
    return saved.isNotEmpty &&
        normalizeBaseUrl(saved) != normalizeBaseUrl(serverBaseUrl);
  }

  /// Guarda la URL elegida. Si coincide con la oficial (o está vacía), borra
  /// la preferencia para volver al valor compilado.
  Future<void> setBaseUrl(String value) async {
    final prefs = await SharedPreferences.getInstance();
    final normalized = normalizeBaseUrl(value);
    if (normalized.isEmpty || normalized == normalizeBaseUrl(serverBaseUrl)) {
      await prefs.remove(_prefsKey);
      return;
    }
    await prefs.setString(_prefsKey, normalized);
  }

  /// Vuelve a la URL oficial.
  Future<void> clearBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey);
  }

  static const MethodChannel _channel = MethodChannel('siga/updater');

  Future<InstalledVersion> installedVersion() async {
    final map = await _channel.invokeMapMethod<String, dynamic>(
      'getVersionInfo',
    );
    return InstalledVersion(
      versionCode: (map?['versionCode'] as num?)?.toInt() ?? 0,
      versionName: map?['versionName'] as String? ?? '',
    );
  }

  /// ABIs del dispositivo en orden de preferencia (canal nativo).
  Future<List<String>> deviceAbis() async {
    final list = await _channel.invokeListMethod<String>('getAbis');
    return list ?? const [];
  }

  /// Consulta `latest.json` y compara con la versión instalada.
  ///
  /// [baseUrl] permite consultar una URL recién tecleada en Ajustes sin pasar
  /// por las preferencias; si no se indica, se usa [getBaseUrl].
  Future<UpdateCheck> check({String? baseUrl}) async {
    final typed = (baseUrl ?? '').trim();
    final base = typed.isEmpty
        ? await getBaseUrl()
        : normalizeBaseUrl(typed);
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 6),
        receiveTimeout: const Duration(seconds: 20),
      ),
    );
    final response = await dio.get<dynamic>('$base/latest.json');
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException('El servidor respondió algo inesperado.');
    }
    final manifest = UpdateManifest.fromJson(data);
    final installed = await installedVersion();
    final apk = archivoParaAbis(await deviceAbis(), manifest.files);
    if (apk == null) {
      throw const FormatException(
        'El servidor no tiene una versión para este teléfono.',
      );
    }

    return UpdateCheck(
      manifest: manifest,
      installed: installed,
      // Se compara el versionCode REAL de la APK para esta ABI (el build
      // split suma offsets: v7a +1000, arm64 +2000…), no el base del pubspec.
      versionCode: apk.versionCode,
      available: apk.versionCode > installed.versionCode,
      apkUrl: '$base/${apk.file}',
    );
  }

  /// Descarga la APK a `<cacheDir>/updates/` (cubierta por el FileProvider).
  ///
  /// [cancelToken] permite abortar desde la UI; Dio borra el archivo parcial
  /// al cancelar (deleteOnError por defecto).
  Future<String> downloadApk(
    String url, {
    void Function(int received, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final dir = await getTemporaryDirectory();
    final updatesDir = Directory('${dir.path}/updates');
    if (!await updatesDir.exists()) {
      await updatesDir.create(recursive: true);
    }
    final path = '${updatesDir.path}/siga-update.apk';
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(minutes: 10),
      ),
    );
    await dio.download(
      url,
      path,
      onReceiveProgress: onProgress,
      cancelToken: cancelToken,
    );
    return path;
  }

  /// Abre el instalador de Android para la APK descargada.
  Future<void> installApk(String path) async {
    await _channel.invokeMethod<bool>('installApk', {'path': path});
  }

  /// Normaliza una URL de servidor: sin espacios ni barras finales.
  static String normalizeBaseUrl(String base) {
    var value = base.trim();
    while (value.endsWith('/')) {
      value = value.substring(0, value.length - 1);
    }
    return value;
  }
}
