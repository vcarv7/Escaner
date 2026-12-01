import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Spinner de 8 puntos: versión nativa del SVG de carga de SIGA.
///
/// El SVG original anima con SMIL (`<animate>`), que `flutter_svg` no
/// reproduce, así que la animación se dibuja acá: cada punto crece y decrece
/// en un tercio del ciclo y arranca 1/8 después del anterior.
class SigaDotsLoader extends StatefulWidget {
  final double size;
  final Color color;
  final Duration duration;

  const SigaDotsLoader({
    super.key,
    this.size = 40,
    this.color = const Color(0xFFCC092F),
    this.duration = const Duration(seconds: 1),
  });

  @override
  State<SigaDotsLoader> createState() => _SigaDotsLoaderState();
}

class _SigaDotsLoaderState extends State<SigaDotsLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Cargando',
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CustomPaint(
            painter: _DotsPainter(
              progreso: _controller.value,
              color: widget.color,
            ),
          ),
        ),
      ),
    );
  }
}

class _DotsPainter extends CustomPainter {
  final double progreso;
  final Color color;

  const _DotsPainter({required this.progreso, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    // Mismas proporciones que el SVG (viewBox 24): anillo de radio 10 y
    // puntos de radio 2.
    final escala = size.width / 24;
    final centro = Offset(size.width / 2, size.height / 2);
    final anillo = 10 * escala;
    final radioMax = 2 * escala;
    final paint = Paint()..color = color;

    for (var i = 0; i < 8; i++) {
      final t = (progreso - i / 8) % 1.0;
      // 0→2 en el primer tercio, 2→0 en el segundo, descansa el resto.
      final pulso = t < 1 / 3
          ? t * 3
          : (t < 2 / 3 ? (2 / 3 - t) * 3 : 0.0);
      if (pulso <= 0) continue;

      final angulo = -math.pi / 2 + i * math.pi / 4;
      final pos = centro + Offset(math.cos(angulo), math.sin(angulo)) * anillo;
      canvas.drawCircle(pos, radioMax * pulso, paint);
    }
  }

  @override
  bool shouldRepaint(_DotsPainter oldDelegate) =>
      oldDelegate.progreso != progreso || oldDelegate.color != color;
}
