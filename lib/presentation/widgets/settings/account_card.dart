import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../pages/login_page.dart';
import '../../providers/auth_provider.dart';
import '../../providers/persona_provider.dart';
import '../dialogs/logout_dialog.dart';
import '../overlay/overlay_message.dart';
import 'settings_card.dart';

/// Tarjeta CUENTA: sin sesión invita a iniciarla; con sesión muestra el
/// usuario y permite cerrarla.
class AccountCard extends StatelessWidget {
  const AccountCard({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final auth = context.watch<AuthProvider>();

    // Sin sesión no hay nada que cerrar: el botón invita a iniciarla, igual
    // que el botón de sesión del AppBar.
    if (!auth.isAuthenticated) {
      return SettingsCard(
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const ValueKey('settings_login_button'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const LoginPage()),
            ),
            icon: const Icon(Icons.login_rounded),
            label: const Text('Iniciar sesión'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
      );
    }

    return SettingsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (auth.username != null) ...[
            Text(
              'Sesión iniciada como',
              style: TextStyle(
                fontSize: 13,
                color: colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              auth.username!,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 16),
          ],
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const ValueKey('settings_logout_button'),
              onPressed: () => LogoutDialog.show(
                context,
                onConfirm: () => _handleLogout(context),
              ),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Cerrar sesión'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                foregroundColor: colorScheme.error,
                side: BorderSide(color: colorScheme.error),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleLogout(BuildContext context) async {
    await context.read<AuthProvider>().logout();
    if (!context.mounted) return;
    // `clearSession` solo aborta el sync en vuelo: NO borra el catálogo de
    // personas. Sin conexión el operador debe seguir escaneando aunque cierre
    // sesión sin querer.
    await context.read<PersonaProvider>().clearSession();
    if (!context.mounted) return;
    OverlayMessage.success(context, 'Sesión cerrada correctamente');
  }
}
