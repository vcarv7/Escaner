import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../../data/services/person_photo_service.dart';

/// Iniciales para el avatar sin foto, con la misma regla del frontend web:
/// primera letra de cada palabra, en mayúsculas, máximo 2
/// ("Pedro Pérez" → "PP").
String inicialesDe(String nombre) {
  final partes = nombre
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (partes.isEmpty) return '';
  final iniciales = partes.map((p) => p[0]).join().toUpperCase();
  return iniciales.length > 2 ? iniciales.substring(0, 2) : iniciales;
}

/// Avatar circular de una persona: foto cuando existe; si no, iniciales
/// sobre el color suave del tipo; y un icono de respaldo cuando tampoco hay
/// nombre (códigos no encontrados en la lista).
class PersonAvatar extends StatefulWidget {
  final String nombre;
  final String? fotoUrl;
  final double size;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData fallbackIcon;

  const PersonAvatar({
    super.key,
    required this.nombre,
    this.fotoUrl,
    this.size = 56,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.fallbackIcon,
  });

  @override
  State<PersonAvatar> createState() => _PersonAvatarState();
}

class _PersonAvatarState extends State<PersonAvatar> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  @override
  void didUpdateWidget(covariant PersonAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fotoUrl != widget.fotoUrl) {
      _bytes = null;
      _cargar();
    }
  }

  Future<void> _cargar() async {
    final url = widget.fotoUrl;
    if (url == null || url.isEmpty) return;
    final bytes = await PersonPhotoService.instance.load(url);
    if (!mounted || bytes == null) return;
    setState(() => _bytes = bytes);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: ClipOval(
        child: ColoredBox(
          color: widget.backgroundColor,
          child: _bytes != null
              ? Image.memory(
                  _bytes!,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                )
              : _buildRespaldo(),
        ),
      ),
    );
  }

  Widget _buildRespaldo() {
    final iniciales = inicialesDe(widget.nombre);
    if (iniciales.isEmpty) {
      return Icon(
        widget.fallbackIcon,
        size: widget.size * 0.5,
        color: widget.foregroundColor,
      );
    }
    return Center(
      child: Text(
        iniciales,
        style: TextStyle(
          fontSize: widget.size * 0.36,
          fontWeight: FontWeight.w600,
          color: widget.foregroundColor,
        ),
      ),
    );
  }
}
