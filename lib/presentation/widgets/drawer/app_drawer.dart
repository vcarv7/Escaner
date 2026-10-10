import 'package:flutter/material.dart';
import 'drawer_constants.dart';
import 'drawer_profile_section.dart';
import 'drawer_trash_section.dart';

/// Menú lateral: perfil del operador y papelera. La exportación a Excel ya no
/// vive acá: es el FAB de la página Reporte.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            const DrawerProfileSection(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: DrawerConstants.spacingSmall,
                ),
                children: const [
                  Divider(),
                  DrawerTrashSection(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
