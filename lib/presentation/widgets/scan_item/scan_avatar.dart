import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/scanner_theme.dart';
import '../../../data/services/foto_persona_service.dart';

/// Avatar compartido por las tarjetas de escaneo: foto de la persona
/// (guardada offline por `personaId`) o iniciales sobre un círculo pastel.
///
/// El color de las iniciales sale de un hash del código, así que es estable
/// entre escaneos. Lo usan la card del Cajero y las cards de Reporte.
class ScanAvatar extends StatefulWidget {
  /// Texto del que salen las iniciales (nombre o código).
  final String texto;

  /// Semilla del color: el código del solapín/tarjeta.
  final String semilla;

  /// Id de la persona para buscar su foto offline. Sin id, solo iniciales.
  final String? personaId;

  final double tamano;

  const ScanAvatar({
    super.key,
    required this.texto,
    required this.semilla,
    this.personaId,
    this.tamano = 48,
  });

  static const _paletas = [
    (
      fondo: ScannerTheme.brand50,
      borde: ScannerTheme.brand100,
      color: ScannerTheme.brand700,
    ),
    (
      fondo: Color(0xFFF3E8FF),
      borde: Color(0xFFE9D5FF),
      color: Color(0xFF7E22CE),
    ),
    (
      fondo: Color(0xFFFEF9C3),
      borde: Color(0xFFFEF08A),
      color: Color(0xFFA16207),
    ),
    (
      fondo: Color(0xFFE0F2FE),
      borde: Color(0xFFBAE6FD),
      color: Color(0xFF0369A1),
    ),
  ];

  String get iniciales {
    final palabras = texto
        .replaceAll(RegExp(r'[()]'), ' ')
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (palabras.isEmpty) return '?';
    if (palabras.length == 1) {
      final p = palabras.first;
      return p.length >= 2 ? p.substring(0, 2).toUpperCase() : p.toUpperCase();
    }
    return (palabras[0][0] + palabras[1][0]).toUpperCase();
  }

  @override
  State<ScanAvatar> createState() => _ScanAvatarState();
}

class _ScanAvatarState extends State<ScanAvatar> {
  late Future<Uint8List?> _foto = FotoPersonaService().cargarOffline(
    widget.personaId,
  );

  @override
  void didUpdateWidget(covariant ScanAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.personaId != widget.personaId) {
      _foto = FotoPersonaService().cargarOffline(widget.personaId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final iniciales = _buildIniciales();
    if (widget.personaId == null) return iniciales;

    return FutureBuilder<Uint8List?>(
      future: _foto,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes == null) return iniciales;
        return Container(
          width: widget.tamano,
          height: widget.tamano,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: ScannerTheme.hairline),
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.memory(
            bytes,
            width: widget.tamano,
            height: widget.tamano,
            fit: BoxFit.cover,
            gaplessPlayback: true,
          ),
        );
      },
    );
  }

  Widget _buildIniciales() {
    final paleta =
        ScanAvatar._paletas[widget.semilla.codeUnits.fold<int>(
              0,
              (a, b) => a + b,
            ) %
            ScanAvatar._paletas.length];
    return Container(
      width: widget.tamano,
      height: widget.tamano,
      decoration: BoxDecoration(
        color: paleta.fondo,
        shape: BoxShape.circle,
        border: Border.all(color: paleta.borde),
      ),
      alignment: Alignment.center,
      child: Text(
        widget.iniciales,
        style: TextStyle(
          fontSize: widget.tamano * 0.3,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: paleta.color,
        ),
      ),
    );
  }
}
