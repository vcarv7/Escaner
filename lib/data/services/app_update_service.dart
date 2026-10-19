import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// Manifiesto que el CI publica como `latest.json` junto a la APK.
class UpdateManifest {
  final int versionCode;
  final String versionName;
  final String file;
  final String notes;

  const UpdateManifest({
    required this.versionCode,
    required this.versionName,
    required this.file,
    required this.notes,
  });

  factory UpdateManifest.fromJson(Map<String, dynamic> json) {
    return UpdateManifest(
      versionCode: (json['versionCode'] as num?)?.toInt() ?? 0,
      versionName: json['versionName'] as String? ?? '',
      file: json['file'] as String? ?? 'app-release.apk',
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
  final bool available;
  final String apkUrl;

  const UpdateCheck({
    required this.manifest,
    required this.installed,
    required this.available,
    required this.apkUrl,
  });
}

/// Actualizador de la app para la fase de prueba.
///
/// El "servidor" es una PC de la red interna que sirve `latest.json` + la APK
/// (el pipeline del CI deja ahí cada build). La URL es fija en
/// [serverBaseUrl]; el operador solo toca "Buscar actualización" en Ajustes
/// (nada automático). Al migrar al servidor final solo cambia esa constante.
class AppUpdateService {
  /// Servidor de actualizaciones. Fase de prueba: la PC del CI en la red
  /// interna. Al migrar al servidor final solo cambia esta constante.
  static const String serverBaseUrl = 'http://10.8.46.247:8090';

  static const MethodChannel _channel = MethodChannel('siga/updater');

  Future<InstalledVersion> installedVersion() async {
    final map =
        await _channel.invokeMapMethod<String, dynamic>('getVersionInfo');
    return InstalledVersion(
      versionCode: (map?['versionCode'] as num?)?.toInt() ?? 0,
      versionName: map?['versionName'] as String? ?? '',
    );
  }

  /// Consulta `latest.json` y compara con la versión instalada.
  Future<UpdateCheck> check() async {
    final base = _normalize(serverBaseUrl);
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 6),
        receiveTimeout: const Duration(seconds: 20),
      ),
    );
    final response = await dio.get<dynamic>('$base/latest.json');
    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        'El servidor de actualizaciones respondió algo inesperado.',
      );
    }
    final manifest = UpdateManifest.fromJson(data);
    final installed = await installedVersion();
    return UpdateCheck(
      manifest: manifest,
      installed: installed,
      available: manifest.versionCode > installed.versionCode,
      apkUrl: '$base/${manifest.file}',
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

  String _normalize(String base) {
    var value = base.trim();
    while (value.endsWith('/')) {
      value = value.substring(0, value.length - 1);
    }
    return value;
  }
}
