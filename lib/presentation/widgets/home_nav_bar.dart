import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/app_theme.dart';

class HomeNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  const HomeNavBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      height: 68,
      selectedIndex: selectedIndex,
      onDestinationSelected: onDestinationSelected,
      destinations: const [
        NavigationDestination(
          key: ValueKey('nav_cajero'),
          // Código de barras con las esquinas de escaneo, como el diseño
          // Stitch: el ícono del Cajero no es un QR.
          icon: _NavSvgIcon(color: AppTheme.secondary),
          selectedIcon: _NavSvgIcon(color: AppTheme.primary),
          label: 'Cajero',
        ),
        NavigationDestination(
          key: ValueKey('nav_reporte'),
          icon: Icon(Icons.description_outlined),
          selectedIcon: Icon(Icons.description),
          label: 'Reporte',
        ),
        NavigationDestination(
          key: ValueKey('nav_configuracion'),
          icon: Icon(Icons.settings_outlined),
          selectedIcon: Icon(Icons.settings),
          label: 'Configuración',
        ),
      ],
    );
  }
}

/// Ícono del Cajero desde el asset: `SvgPicture` no hereda el `IconTheme` del
/// `NavigationBar`, así que el color se pasa explícito en cada estado.
class _NavSvgIcon extends StatelessWidget {
  final Color color;

  const _NavSvgIcon({required this.color});

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/images/icons/cajero_barcode.svg',
      width: 24,
      height: 24,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}
