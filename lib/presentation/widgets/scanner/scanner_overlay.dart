import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Capa visual sobre la cámara del home: degradado superior, scrim, la banda
/// horizontal del código de barras y sus esquinas blancas.
///
/// No recibe gestos: el preview de abajo sigue siendo el que responde a los
/// toques (linterna, teclado, indicador de estado).
class ScannerOverlay extends StatelessWidget {
  /// Con el escaneo bloqueado no se dibuja la banda.
  final bool visible;

  const ScannerOverlay({super.key, this.visible = true});

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();

    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Zona reservada abajo para la fila de botones (56 + 12 de aire).
          const zonaAcciones = 68.0;
          // Banda horizontal, como el visor de una lectora de barras: casi
          // todo el ancho y alta, porque las barras de los pases son gruesas.
          final ancho = math.min(constraints.maxWidth - 32, 420.0);
          final barra = MediaQuery.of(context).padding.top;
          final disponible = math.max(
            0.0,
            constraints.maxHeight - barra - zonaAcciones,
          );
          final alto = math.min(140.0, math.max(76.0, disponible - 24));
          final izquierda = (constraints.maxWidth - ancho) / 2;
          final arriba = barra + math.max(8.0, (disponible - alto) / 2);
          final marco = Rect.fromLTWH(izquierda, arriba, ancho, alto);

          return Stack(
            children: [
              // Oscurece la barra superior para que el AppBar se lea sobre
              // cualquier escena.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 160,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.55),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              Positioned.fill(child: CustomPaint(painter: _ScrimPainter(marco))),
              Positioned.fromRect(
                rect: marco,
                child: CustomPaint(
                  painter: _EsquinasPainter(color: Colors.white),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Velo negro con un hueco redondeado por donde se ve limpia la cámara.
class _ScrimPainter extends CustomPainter {
  final Rect marco;

  const _ScrimPainter(this.marco);

  @override
  void paint(Canvas canvas, Size size) {
    final hueco = RRect.fromRectAndRadius(marco, const Radius.circular(10));
    final camino = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(hueco)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(
      camino,
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );
  }

  @override
  bool shouldRepaint(_ScrimPainter oldDelegate) => oldDelegate.marco != marco;
}

/// Cuatro esquinas en L blancas: delimitan la banda sin competir con el color
/// de marca.
class _EsquinasPainter extends CustomPainter {
  final Color color;

  const _EsquinasPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    const largo = 26.0;
    final w = size.width;
    final h = size.height;

    final camino = Path()
      ..moveTo(0, largo)
      ..lineTo(0, 0)
      ..lineTo(largo, 0)
      ..moveTo(w - largo, 0)
      ..lineTo(w, 0)
      ..lineTo(w, largo)
      ..moveTo(w, h - largo)
      ..lineTo(w, h)
      ..lineTo(w - largo, h)
      ..moveTo(largo, h)
      ..lineTo(0, h)
      ..lineTo(0, h - largo);

    canvas.drawPath(
      camino,
      Paint()
        ..color = color
        ..strokeWidth = 4
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_EsquinasPainter oldDelegate) =>
      oldDelegate.color != color;
}
