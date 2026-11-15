import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../../domain/entities/categoria.dart';

/// Caché en disco del nomenclador de categorías.
///
/// Se descarga junto con las personas (misma sincronización, sin botón ni fase
/// propia) y sobrevive sin conexión. Sin este archivo no se puede clasificar
/// una fila del PDF oficial: el `categoria` de la persona es solo un id.
class CategoriaCacheService {
  Future<File> _getCacheFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/categorias_cache.json');
  }

  Future<List<Categoria>> loadCache() async {
    try {
      final file = await _getCacheFile();
      if (!await file.exists()) return [];

      final content = await file.readAsString();
      if (content.isEmpty) return [];

      final jsonList = json.decode(content) as List<dynamic>;
      return jsonList
          .whereType<Map<String, dynamic>>()
          .map(Categoria.fromJson)
          .where((c) => c.id > 0 && c.nombre.isNotEmpty)
          .toList();
    } catch (e) {
      // En los tests de widget no hay path_provider: no es un error de datos.
      if (e is! MissingPluginException) {
        debugPrint('CategoriaCacheService.loadCache error: $e');
      }
      return [];
    }
  }

  Future<void> saveCache(List<Categoria> categorias) async {
    try {
      final file = await _getCacheFile();
      final jsonList = categorias.map((c) => c.toJson()).toList();
      await file.writeAsString(json.encode(jsonList));
    } catch (e) {
      debugPrint('CategoriaCacheService.saveCache error: $e');
    }
  }

  Future<void> clearCache() async {
    try {
      final file = await _getCacheFile();
      if (await file.exists()) await file.delete();
    } catch (e) {
      debugPrint('CategoriaCacheService.clearCache error: $e');
    }
  }
}
