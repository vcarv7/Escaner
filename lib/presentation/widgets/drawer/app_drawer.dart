import 'package:flutter/material.dart';
import 'drawer_profile_section.dart';

/// Menú lateral: el perfil del operador. La exportación es el FAB de Reporte
/// y la papelera se eliminó: los escaneos vencen solos a los 30 días.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: const [
            DrawerProfileSection(),
            Spacer(),
          ],
        ),
      ),
    );
  }
}
