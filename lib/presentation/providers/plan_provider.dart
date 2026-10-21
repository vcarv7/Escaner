import 'package:flutter/foundation.dart';
import '../../data/services/plan_storage_service.dart';
import '../../domain/entities/evento.dart';

/// Planes de comidas por (evento, día).
///
/// Informativo para el operador —muestra cuántas comidas quedan— y a la vez
/// bloqueante: sin plan, o con el plan agotado, el escaneo de ese evento se
/// corta hasta crear/ampliar el plan o cambiar de evento.
class PlanProvider extends ChangeNotifier {
  final Map<String, int> _limites = {};

  /// Límite del plan del evento/día, o null si todavía no existe.
  int? limiteDe(Evento evento, DateTime dia) =>
      _limites[PlanStorageService.clave(evento, dia)];

  /// Restante del plan: límite menos [consumidas] (pases válidos locales),
  /// sin bajar de 0. null si el evento/día no tiene plan.
  int? restantes(Evento evento, DateTime dia, int consumidas) {
    final limite = limiteDe(evento, dia);
    if (limite == null) return null;
    final resto = limite - consumidas;
    return resto < 0 ? 0 : resto;
  }

  Future<void> init() async {
    _limites
      ..clear()
      ..addAll(await PlanStorageService.load());
    notifyListeners();
  }

  /// Crea o edita el plan del evento/día (la validación contra lo ya escaneado
  /// la hace el diálogo antes de llamar acá).
  Future<void> definirPlan(Evento evento, DateTime dia, int limite) async {
    _limites[PlanStorageService.clave(evento, dia)] = limite;
    await PlanStorageService.save(_limites);
    notifyListeners();
  }

  /// Ajusta el plan del evento/día sumando [delta] comidas.
  ///
  /// Un [delta] negativo quita comidas (el diálogo valida los límites). Si el
  /// evento/día todavía no tiene plan, arranca en 0. Persiste el total
  /// resultante y lo devuelve para que el llamador pueda mostrarlo.
  Future<int> ajustarComidas(Evento evento, DateTime dia, int delta) async {
    final nuevoTotal = (limiteDe(evento, dia) ?? 0) + delta;
    _limites[PlanStorageService.clave(evento, dia)] = nuevoTotal;
    await PlanStorageService.save(_limites);
    notifyListeners();
    return nuevoTotal;
  }
}
