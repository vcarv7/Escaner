import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../pages/login_page.dart';

/// Acceso a la sesión en el AppBar: sin sesión muestra el ícono de login y
/// con sesión, la inicial del operador. El tap siempre abre el login
/// (re-autenticarse o cambiar de operador): cerrar sesión vive en Ajustes.
class SessionButton extends StatelessWidget {
  const SessionButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        if (auth.isAuthenticated) {
          return _AvatarInicial(username: auth.username);
        }
        return Semantics(
          label: 'Iniciar sesión',
          child: IconButton(
            key: const ValueKey('session_login_button'),
            icon: const Icon(Icons.login_rounded),
            tooltip: 'Iniciar sesión',
            onPressed: () => _abrirLogin(context),
          ),
        );
      },
    );
  }

  static void _abrirLogin(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const LoginPage()),
    );
  }
}

/// Círculo con la inicial del operador. Sin nombre recuperable cae a un ícono
/// genérico: antes que una letra inventada, un rostro.
class _AvatarInicial extends StatelessWidget {
  final String? username;

  const _AvatarInicial({required this.username});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final nombre = username?.trim() ?? '';
    final inicial =
        nombre.isEmpty ? null : nombre.substring(0, 1).toUpperCase();
    final descripcion = nombre.isEmpty ? 'Sesión activa' : 'Sesión de $nombre';

    return Center(
      child: Semantics(
        label: descripcion,
        button: true,
        child: Tooltip(
          message: descripcion,
          child: InkWell(
            key: const ValueKey('session_avatar'),
            customBorder: const CircleBorder(),
            onTap: () => SessionButton._abrirLogin(context),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: colorScheme.primary,
              child: inicial == null
                  ? Icon(Icons.person, size: 18, color: colorScheme.onPrimary)
                  : Text(
                      inicial,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onPrimary,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
