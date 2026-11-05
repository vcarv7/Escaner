import 'package:flutter/material.dart';

import '../common/akar_icon.dart';

/// Indicador de estado del escáner: verde cuando la cámara puede escanear,
/// rojo cuando está bloqueada.
///
/// Pensado para operadores mayores: el ícono va siempre al 100% de opacidad,
/// con fondo oscuro y borde blanco para recortarse sobre cualquier escena. El
/// latido es solo un halo exterior, nunca apaga el ícono.
class LiveIndicator extends StatefulWidget {
  final bool active;

  const LiveIndicator({super.key, required this.active});

  @override
  State<LiveIndicator> createState() => _LiveIndicatorState();
}

class _LiveIndicatorState extends State<LiveIndicator>
    with SingleTickerProviderStateMixin {
  static const Color _verde = Color(0xFF00E676);
  static const Color _rojo = Color(0xFFEF5350);

  late final AnimationController _latido = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _latido.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant LiveIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active == widget.active) return;
    if (widget.active) {
      _latido.repeat(reverse: true);
    } else {
      _latido.stop();
    }
  }

  @override
  void dispose() {
    _latido.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activo = widget.active;
    final color = activo ? _verde : _rojo;

    return Semantics(
      label: activo ? 'Escáner activo' : 'Escáner detenido',
      child: AnimatedBuilder(
        animation: _latido,
        child: AkarIcon(nombre: 'live', tamano: 28, color: color),
        builder: (context, child) {
          final t = _latido.value;
          return Container(
            key: const ValueKey('live_indicator'),
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.55),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.9),
                width: 1.5,
              ),
              boxShadow: activo
                  ? [
                      BoxShadow(
                        color: _verde.withValues(alpha: 0.35 + 0.35 * t),
                        blurRadius: 10 + 8 * t,
                        spreadRadius: 1.5 + 1.5 * t,
                      ),
                    ]
                  : null,
            ),
            child: child,
          );
        },
      ),
    );
  }
}
