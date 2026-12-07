import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/update_monitor.dart';
import 'update_banner.dart';

/// Coloca el aviso de actualización por encima de todas las rutas.
///
/// Vive en `MaterialApp.builder`, fuera del Navigator: así también se ve en
/// Login y sobre los diálogos. Cuando no hay aviso devuelve el árbol intacto,
/// sin cambiar el layout de la app.
class UpdateBannerHost extends StatelessWidget {
  final Widget child;
  final GlobalKey<NavigatorState> navigatorKey;

  const UpdateBannerHost({
    super.key,
    required this.child,
    required this.navigatorKey,
  });

  void _ver(BuildContext context) {
    // Toca "Ver" desde Login o sobre un diálogo: se vuelve al Home, que
    // escucha la solicitud y cambia a Configuración → Actualización.
    navigatorKey.currentState?.popUntil((route) => route.isFirst);
    context.read<UpdateMonitor>().solicitarVerActualizacion();
  }

  @override
  Widget build(BuildContext context) {
    final monitor = context.watch<UpdateMonitor>();
    final check = monitor.actualizacionDisponible;
    if (check == null) return child;

    final media = MediaQuery.of(context);
    return Column(
      children: [
        UpdateBanner(
          check: check,
          onVer: () => _ver(context),
          onDescartar: monitor.descartar,
        ),
        Expanded(
          // El banner ya ocupa la barra de estado: las pantallas de abajo no
          // deben volver a sumar ese padding superior.
          child: MediaQuery(
            data: media.copyWith(
              padding: media.padding.copyWith(top: 0),
              viewPadding: media.viewPadding.copyWith(top: 0),
            ),
            child: child,
          ),
        ),
      ],
    );
  }
}
