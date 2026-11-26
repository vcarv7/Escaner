import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../../domain/entities/tarjeta.dart';

/// Meta de la sincronización de tarjetas, en su propio archivo.
///
/// Va separada de la de personas a propósito: son dos catálogos con
/// sincronizaciones independientes, y una tarjeta vieja no debe hacer parecer
/// viejo el catálogo de personas (ni al revés).
class TarjetaSyncMeta {
  final DateTime lastSync;
  final int totalCount;

  /// Versión del esquema guardado en disco, para poder avisar cuando a la
  /// caché le falte un dato que la app ya usa.
  final int version;

  TarjetaSyncMeta({
    required this.lastSync,
    required this.totalCount,
    this.version = TarjetaCacheService.versionActual,
  });

  Map<String, dynamic> toJson() => {
    'lastSync': lastSync.toIso8601String(),
    'totalCount': totalCount,
    'version': version,
  };

  factory TarjetaSyncMeta.fromJson(Map<String, dynamic> json) => TarjetaSyncMeta(
    lastSync: DateTime.parse(json['lastSync'] as String),
    totalCount: json['totalCount'] as int? ?? 0,
    version: json['version'] as int? ?? 1,
  );
}

/// Caché del catálogo de tarjetas en el teléfono.
///
/// Mismo criterio que las personas: el escaneo resuelve contra el disco, así
/// que la app sigue funcionando sin conexión durante días.
class TarjetaCacheService {
  /// Versión del esquema del catálogo de tarjetas en disco.
  ///
  /// 1 = con los datos que muestra la card (estado, tipo y vencimiento) y el
  /// vínculo con la persona asignada.
  static const int versionActual = 1;

  Future<File> _getCacheFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/tarjetas_cache.json');
  }

  Future<File> _getMetaFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/tarjetas_meta.json');
  }

  Future<List<Tarjeta>> loadCache() async {
    try {
      final file = await _getCacheFile();
      if (!await file.exists()) return [];

      final content = await file.readAsString();
      if (content.isEmpty) return [];

      final List<dynamic> jsonList = json.decode(content);
      return jsonList
          .whereType<Map<String, dynamic>>()
          .map(Tarjeta.fromMap)
          .toList();
    } catch (e) {
      debugPrint('TarjetaCacheService.loadCache error: $e');
      return [];
    }
  }

  Future<void> saveCache(List<Tarjeta> tarjetas) async {
    try {
      final file = await _getCacheFile();
      final jsonList = tarjetas.map((t) => t.toMap()).toList();
      await file.writeAsString(json.encode(jsonList));
    } catch (e) {
      debugPrint('TarjetaCacheService.saveCache error: $e');
    }
  }

  Future<void> saveCacheWithMeta(
    List<Tarjeta> tarjetas,
    TarjetaSyncMeta meta,
  ) async {
    try {
      await Future.wait([saveCache(tarjetas), saveMeta(meta)]);
    } catch (e) {
      debugPrint('TarjetaCacheService.saveCacheWithMeta error: $e');
    }
  }

  Future<TarjetaSyncMeta?> loadMeta() async {
    try {
      final file = await _getMetaFile();
      if (!await file.exists()) return null;

      final content = await file.readAsString();
      if (content.isEmpty) return null;

      return TarjetaSyncMeta.fromJson(
        json.decode(content) as Map<String, dynamic>,
      );
    } catch (e) {
      debugPrint('TarjetaCacheService.loadMeta error: $e');
      return null;
    }
  }

  Future<void> saveMeta(TarjetaSyncMeta meta) async {
    try {
      final file = await _getMetaFile();
      await file.writeAsString(json.encode(meta.toJson()));
    } catch (e) {
      debugPrint('TarjetaCacheService.saveMeta error: $e');
    }
  }

  /// true si la caché en disco es de una versión anterior a la que usa la app:
  /// le falta algún dato y hay que sincronizar para tenerlo.
  Future<bool> catalogoDesactualizado() async {
    final meta = await loadMeta();
    if (meta == null) return false;
    return meta.version < versionActual;
  }

  Future<void> clearCache() async {
    try {
      final cacheFile = await _getCacheFile();
      final metaFile = await _getMetaFile();
      await Future.wait([cacheFile.delete(), metaFile.delete()]);
    } catch (e) {
      debugPrint('TarjetaCacheService.clearCache error: $e');
    }
  }
}
