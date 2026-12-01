import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Ícono de Akar Icons (MIT) servido desde `assets/images/icons/`.
///
/// Si [color] es null hereda el color del `IconTheme` (botones y FABs) o, en
/// su defecto, el `onSurface` del tema.
class AkarIcon extends StatelessWidget {
  final String nombre;
  final double tamano;
  final Color? color;

  const AkarIcon({
    super.key,
    required this.nombre,
    this.tamano = 18,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colorFinal =
        color ??
        IconTheme.of(context).color ??
        Theme.of(context).colorScheme.onSurface;
    return SvgPicture.asset(
      'assets/images/icons/$nombre.svg',
      width: tamano,
      height: tamano,
      colorFilter: ColorFilter.mode(colorFinal, BlendMode.srcIn),
    );
  }
}
