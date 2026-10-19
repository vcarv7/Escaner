import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/evento.dart';

/// Persistencia de los planes de comidas (evento + día → comidas).
///
/// El plan es informativo para el operador: no expira ni se poda; cada día
/// usa el suyo y los de días anteriores quedan guardados sin usarse.
class PlanStorageService {
  static const String _key = 'planes_evento';

  /// Clave estable de un plan dentro del mapa guardado.
  static String clave(Evento evento, DateTime fecha) {
    final y = fecha.year.toString().padLeft(4, '0');
    final m = fecha.month.toString().padLeft(2, '0');
    final d = fecha.day.toString().padLeft(2, '0');
    return '${evento.name}|$y-$m-$d';
  }

  static Future<Map<String, int>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return {
        for (final entry in decoded.entries)
          if (entry.key is String && entry.value is int)
            entry.key as String: entry.value as int,
      };
    } catch (_) {
      // Dato corrupto: se arranca sin planes en vez de romper el arranque.
      return {};
    }
  }

  static Future<bool> save(Map<String, int> planes) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(planes));
      return true;
    } catch (_) {
      return false;
    }
  }
}
