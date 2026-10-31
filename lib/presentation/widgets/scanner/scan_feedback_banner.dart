import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../providers/scan_feedback_provider.dart';

/// Banner del resultado del escaneo, encima de la cámara.
///
/// Verde con check, ámbar con alerta o rojo con bloqueo: el operador ve el
/// resultado en el mismo lugar donde apunta, sin buscar un toast. No recibe
/// gestos y se oculta solo (el `ScanFeedbackProvider` limpia el evento).
class ScanFeedbackBanner extends StatelessWidget {
  const ScanFeedbackBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final evento = context.watch<ScanFeedbackProvider>().actual;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, -0.25),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: evento == null
          ? const SizedBox.shrink()
          : _Banner(key: ValueKey(evento.id), evento: evento),
    );
  }
}

class _Banner extends StatelessWidget {
  final ScanFeedbackEvent evento;

  const _Banner({super.key, required this.evento});

  Color get _color => switch (evento.tipo) {
    ScanFeedbackType.success => AppTheme.success,
    ScanFeedbackType.warning => AppTheme.warning,
    ScanFeedbackType.error => const Color(0xFFB71C1C),
  };

  IconData get _icono => switch (evento.tipo) {
    ScanFeedbackType.success => Icons.check_circle_rounded,
    ScanFeedbackType.warning => Icons.error_rounded,
    ScanFeedbackType.error => Icons.block_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final subtitulo = evento.subtitulo;
    final etiqueta = subtitulo == null
        ? evento.titulo
        : '${evento.titulo}, $subtitulo';

    return Semantics(
      liveRegion: true,
      label: etiqueta,
      child: Container(
        decoration: BoxDecoration(
          color: _color,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsetsDirectional.only(
          start: 14,
          end: 4,
          top: 10,
          bottom: 10,
        ),
        child: Row(
          children: [
            Icon(_icono, color: Colors.white, size: 28),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    evento.titulo,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      height: 1.15,
                    ),
                  ),
                  if (subtitulo != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitulo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        height: 1.2,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            IconButton(
              key: const ValueKey('scan_feedback_close'),
              onPressed: () =>
                  context.read<ScanFeedbackProvider>().cerrar(),
              icon: const Icon(Icons.close, size: 20),
              color: Colors.white,
              tooltip: 'Cerrar aviso',
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }
}
