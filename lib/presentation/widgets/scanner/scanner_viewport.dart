import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/scanner_theme.dart';

/// Marco horizontal del QR dentro de la banda de cámara.
///
/// Ocupa casi todo el ancho de la banda y solo deja libres los tres vértices
/// que no usa el botón de linterna: la linterna se monta dentro del marco, en
/// su esquina superior derecha, así que esa esquina no pinta corchete.
///
/// Es público para poder probarlo sin cámara.
class ScannerViewport extends StatelessWidget {
  /// Línea animada que barre el marco de arriba a abajo.
  final Animation<double> beam;

  /// Contenido anclado a la esquina superior derecha del marco (linterna).
  final Widget? trailing;

  const ScannerViewport({super.key, required this.beam, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final ancho = math.max(
            0.0,
            math.min(
              constraints.maxWidth - ScannerTheme.viewportHorizontalInset * 2,
              ScannerTheme.viewportMaxWidth,
            ),
          );
          final alto = math.max(
            0.0,
            constraints.maxHeight - ScannerTheme.viewportVerticalInset * 2,
          );

          return SizedBox(
            key: const ValueKey('scanner_frame'),
            width: ancho,
            height: alto,
            child: Stack(
              children: [
                // Esquinas (16x16, borde 2) en los tres vértices que quedan
                // libres; el superior derecho lo ocupa la linterna.
                const _Corners(),
                AnimatedBuilder(
                  animation: beam,
                  builder: (context, _) {
                    final y = 6 + (alto - 12) * beam.value;
                    return Positioned(
                      top: y,
                      left: 6,
                      right: 6,
                      child: Container(
                        key: const ValueKey('scanner_beam'),
                        height: 2,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              ScannerTheme.brand500,
                              Colors.transparent,
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Color(0x99F43F5E),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                // La linterna queda a ras de la esquina superior derecha del
                // marco.
                if (trailing != null)
                  Positioned(top: 0, right: 0, child: trailing!),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Corners extends StatelessWidget {
  const _Corners();

  static const double _lado = 16;
  static const Color _color = Color(0xB3FFFFFF);

  @override
  Widget build(BuildContext context) {
    const radio = Radius.circular(ScannerTheme.radiusCorner);
    return const Stack(
      children: [
        Align(
          alignment: Alignment.topLeft,
          child: _Esquina(
            key: ValueKey('frame_corner_top_left'),
            top: true,
            left: true,
            radius: BorderRadius.only(topLeft: radio),
          ),
        ),
        Align(
          alignment: Alignment.bottomLeft,
          child: _Esquina(
            key: ValueKey('frame_corner_bottom_left'),
            bottom: true,
            left: true,
            radius: BorderRadius.only(bottomLeft: radio),
          ),
        ),
        Align(
          alignment: Alignment.bottomRight,
          child: _Esquina(
            key: ValueKey('frame_corner_bottom_right'),
            bottom: true,
            right: true,
            radius: BorderRadius.only(bottomRight: radio),
          ),
        ),
      ],
    );
  }
}

/// Una esquina del marco: solo pinta los dos lados que le tocan, para que el
/// centro del viewport quede limpio.
class _Esquina extends StatelessWidget {
  final bool top;
  final bool bottom;
  final bool left;
  final bool right;
  final BorderRadius radius;

  const _Esquina({
    super.key,
    this.top = false,
    this.bottom = false,
    this.left = false,
    this.right = false,
    this.radius = BorderRadius.zero,
  });

  @override
  Widget build(BuildContext context) {
    const lado = BorderSide(color: _Corners._color, width: 2);
    return Container(
      width: _Corners._lado,
      height: _Corners._lado,
      decoration: BoxDecoration(
        border: Border(
          top: top ? lado : BorderSide.none,
          bottom: bottom ? lado : BorderSide.none,
          left: left ? lado : BorderSide.none,
          right: right ? lado : BorderSide.none,
        ),
        borderRadius: radius,
      ),
    );
  }
}
