import 'package:flutter/widgets.dart';

/// Observador global de rutas: el escáner lo usa para pausar la cámara
/// mientras haya un diálogo (u otra página) encima.
///
/// Se tipa como [ModalRoute] — y no `PageRoute` — porque los diálogos no son
/// PageRoute: con el tipo angosto el observer no notificaría por ellos.
final RouteObserver<ModalRoute<dynamic>> routeObserver =
    RouteObserver<ModalRoute<dynamic>>();
