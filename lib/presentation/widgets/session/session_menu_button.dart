import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/settings_theme.dart';
import '../../pages/login_page.dart';
import '../../providers/auth_provider.dart';
import '../../providers/persona_provider.dart';
import '../../providers/tarjeta_provider.dart';
import '../dialogs/logout_dialog.dart';
import '../overlay/overlay_message.dart';

/// Avatar de cuenta del AppBar de Configuración.
///
/// Con sesión abre el menú «Operador SIGA» + usuario + «Cerrar sesión».
/// Sin sesión el menú muestra «Iniciar Sesión» y abre el login.
class SessionMenuButton extends StatelessWidget {
  const SessionMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return PopupMenuButton<String>(
      key: const ValueKey('session_avatar_menu'),
      tooltip: 'Cuenta',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 8),
      color: SettingsTheme.card,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SettingsTheme.radiusCard),
      ),
      constraints: const BoxConstraints(minWidth: 230, maxWidth: 280),
      onSelected: (value) {
        switch (value) {
          case 'login':
            unawaited(_openLogin(context));
            break;
          case 'logout':
            unawaited(_confirmLogout(context));
            break;
        }
      },
      itemBuilder: (context) => [
        if (!auth.isAuthenticated)
          const PopupMenuItem<String>(
            key: ValueKey('session_login_item'),
            value: 'login',
            padding: EdgeInsets.zero,
            child: _AccountHeader.loggedOut(),
          )
        else ...[
          PopupMenuItem<String>(
            enabled: false,
            padding: EdgeInsets.zero,
            child: _AccountHeader.loggedIn(auth.username),
          ),
          const PopupMenuDivider(height: 1, color: SettingsTheme.divider),
          const PopupMenuItem<String>(
            key: ValueKey('session_logout_item'),
            value: 'logout',
            child: Row(
              children: [
                Icon(
                  Icons.logout_rounded,
                  size: 16,
                  color: SettingsTheme.brand,
                ),
                SizedBox(width: 8),
                Text(
                  'Cerrar sesión',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: SettingsTheme.brand,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
      child: SizedBox(
        key: const ValueKey('session_avatar'),
        width: 48,
        height: 48,
        child: Center(
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: SettingsTheme.card,
              shape: BoxShape.circle,
              border: Border.all(
                color: SettingsTheme.optionBorder.withValues(alpha: 0.8),
              ),
              boxShadow: SettingsTheme.cardShadow,
            ),
            child: const Icon(
              Icons.person_outline,
              size: 20,
              color: SettingsTheme.bodyStrong,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openLogin(BuildContext context) async {
    await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const LoginPage()));
  }

  Future<void> _confirmLogout(BuildContext context) async {
    await LogoutDialog.show(context, onConfirm: () => _logout(context));
  }

  Future<void> _logout(BuildContext context) async {
    await context.read<AuthProvider>().logout();
    if (!context.mounted) return;
    // `clearSession` solo aborta el sync en vuelo: NO borra el catálogo de
    // personas (ni el de tarjetas). Sin conexión el operador debe seguir
    // escaneando aunque cierre sesión sin querer.
    await context.read<PersonaProvider>().clearSession();
    if (!context.mounted) return;
    await context.read<TarjetaProvider?>()?.clearSession();
    if (!context.mounted) return;
    OverlayMessage.success(context, 'Sesión cerrada correctamente');
  }
}

class _AccountHeader extends StatelessWidget {
  final String? username;
  final bool loggedIn;

  const _AccountHeader.loggedOut() : username = null, loggedIn = false;

  const _AccountHeader.loggedIn(this.username) : loggedIn = true;

  @override
  Widget build(BuildContext context) {
    if (!loggedIn) {
      return const Padding(
        padding: EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(Icons.login_rounded, size: 18, color: SettingsTheme.brand),
            SizedBox(width: 8),
            Text(
              'Iniciar Sesión',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: SettingsTheme.title,
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Operador SIGA',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: SettingsTheme.title,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            username ?? 'Sesión iniciada',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: SettingsTheme.muted),
          ),
        ],
      ),
    );
  }
}
