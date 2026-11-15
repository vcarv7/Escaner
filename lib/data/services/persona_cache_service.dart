import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart';
import '../../domain/entities/persona.dart';

class SyncMeta {
  final DateTime lastSync;
  final int totalCount;
  final String? etag;

  /// Versión del esquema del catálogo guardado en disco.
  ///
  /// 1 = catálogo descargado antes de que la app guardara el CI de la
  /// persona (no alcanza para calcular la edad). 2 = con el CI. 3 = con la
  /// categoría de persona, que necesita el PDF oficial.
  final int version;

  SyncMeta({
    required this.lastSync,
    required this.totalCount,
    this.etag,
    this.version = PersonaCacheService.versionActual,
  });

  Map<String, dynamic> toJson() => {
    'lastSync': lastSync.toIso8601String(),
    'totalCount': totalCount,
    'etag': etag,
    'version': version,
  };

  factory SyncMeta.fromJson(Map<String, dynamic> json) => SyncMeta(
    lastSync: DateTime.parse(json['lastSync'] as String),
    totalCount: json['totalCount'] as int,
    etag: json['etag'] as String?,
    // Un meta escrito antes de que existiera la versión es un catálogo viejo:
    // la app no puede saber qué datos le faltan, así que los da por perdidos.
    version: json['version'] as int? ?? 1,
  );
}

class PersonaCacheService {
  /// Versión del esquema del catálogo en disco.
  ///
  /// Sube cuando la app guarda un dato nuevo de la persona. Al subirla, la app
  /// reconoce el catálogo que hay en el teléfono como viejo y avisa que hay que
  /// sincronizar, en vez de dejar que el operador piense que la app está rota.
  ///
  /// 1 = sin el CI de la persona. 2 = con el CI. 3 = con la categoría de
  /// persona (`categoria`), que necesita el PDF oficial.
  static const int versionActual = 3;

  Future<File> _getCacheFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/personas_cache.json');
  }

  Future<File> _getMetaFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/sync_meta.json');
  }

  Future<List<Persona>> loadCache() async {
    try {
      final file = await _getCacheFile();
      if (!await file.exists()) return [];

      final content = await file.readAsString();
      if (content.isEmpty) return [];

      final List<dynamic> jsonList = json.decode(content);
      return jsonList
          .whereType<Map<String, dynamic>>()
          .map(Persona.fromMap)
          .toList();
    } catch (e) {
      debugPrint('PersonaCacheService.loadCache error: $e');
      return [];
    }
  }

  Future<void> saveCache(List<Persona> personas) async {
    try {
      final file = await _getCacheFile();
      final jsonList = personas.map((p) => p.toMap()).toList();
      await file.writeAsString(json.encode(jsonList));
    } catch (e) {
      debugPrint('PersonaCacheService.saveCache error: $e');
    }
  }

  Future<void> saveCacheWithMeta(List<Persona> personas, SyncMeta meta) async {
    try {
      await Future.wait([
        saveCache(personas),
        saveMeta(meta),
      ]);
    } catch (e) {
      debugPrint('PersonaCacheService.saveCacheWithMeta error: $e');
    }
  }

  Future<SyncMeta?> loadMeta() async {
    try {
      final file = await _getMetaFile();
      if (!await file.exists()) return null;

      final content = await file.readAsString();
      if (content.isEmpty) return null;

      return SyncMeta.fromJson(json.decode(content) as Map<String, dynamic>);
    } catch (e) {
      debugPrint('PersonaCacheService.loadMeta error: $e');
      return null;
    }
  }

  Future<void> saveMeta(SyncMeta meta) async {
    try {
      final file = await _getMetaFile();
      await file.writeAsString(json.encode(meta.toJson()));
    } catch (e) {
      debugPrint('PersonaCacheService.saveMeta error: $e');
    }
  }

  /// true si el catálogo en disco es de una versión anterior a la que usa la
  /// app: le falta algún dato y hay que sincronizar para tenerlo.
  ///
  /// No invalida el catálogo: el que hay en disco sigue sirviendo para
  /// escanear (código, nombre, foto). Solo avisa de que está desactualizado.
  Future<bool> catalogoDesactualizado() async {
    final meta = await loadMeta();
    if (meta == null) return false;
    return meta.version < versionActual;
  }

  Future<void> clearCache() async {
    try {
      final cacheFile = await _getCacheFile();
      final metaFile = await _getMetaFile();
      await Future.wait([
        cacheFile.delete(),
        metaFile.delete(),
      ]);
    } catch (e) {
      debugPrint('PersonaCacheService.clearCache error: $e');
    }
  }
}
