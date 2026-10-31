import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../common/akar_icon.dart';

/// Indicador de estado del escáner: verde y con latido cuando la cámara puede
/// escanear, rojo y estático cuando está bloqueada.
class LiveIndicator extends StatefulWidget {
  final bool active;

  const LiveIndicator({super.key, required this.active});

  @override
  State<LiveIndicator> createState() => _LiveIndicatorState();
}

class _LiveIndicatorState extends State<LiveIndicator>
    with SingleTickerProviderStateMixin {
  static const Color _rojo = Color(0xFFE53935);

  late final AnimationController _latido = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  late final Animation<double> _opacidad = Tween<double>(
    begin: 0.55,
    end: 1,
  ).animate(CurvedAnimation(parent: _latido, curve: Curves.easeInOut));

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

    return Semantics(
      label: activo ? 'Escáner activo' : 'Escáner detenido',
      child: Container(
        width: 30,
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.38),
          shape: BoxShape.circle,
        ),
        child: FadeTransition(
          opacity: activo
              ? _opacidad
              : const AlwaysStoppedAnimation<double>(1),
          child: AkarIcon(
            nombre: 'live',
            tamano: 16,
            color: activo ? AppTheme.success : _rojo,
          ),
        ),
      ),
    );
  }
}
