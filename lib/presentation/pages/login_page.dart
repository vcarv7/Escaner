import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dio/dio.dart';
import 'dart:async';
import '../providers/auth_provider.dart';
import '../providers/persona_provider.dart';
import '../widgets/overlay/overlay_message.dart';
import '../../data/services/auth_token_storage.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  /// Ancho del bloque de acceso (campos + botón). En un móvil de 360 dp deja
  /// ~40 dp de margen por lado; sin este tope el formulario llegaba a 312 dp y
  /// se veía pegado a los bordes. En pantallas más angostas se recorta solo.
  static const double _formWidth = 300;

  /// Fondo de la pantalla, más limpio que el rosado del tema general.
  static const Color _background = Color(0xFFFAF8F8);
  static const Color _muted = Color(0xFF6C757D);

  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _usernameFocus = FocusNode();
  final _passwordFocus = FocusNode();
  bool _obscurePassword = true;

  /// Token del login en vuelo. Vive en un campo, y no como variable local de
  /// `_handleLogin`, únicamente para que `dispose` pueda cancelarlo si el
  /// operador sale de la pantalla a mitad de la petición.
  CancelToken? _loginCancelToken;

  @override
  void initState() {
    super.initState();
    _prellenarUsuario();
  }

  /// Solo el usuario: no hay checkbox de sesión porque el almacenamiento seguro
  /// no sobrevive al arranque en frío, y ofrecer "Recordarme" sería prometer algo
  /// que la app no cumple. Guardar el nombre no promete nada y ahorra escribirlo.
  Future<void> _prellenarUsuario() async {
    final username = await AuthTokenStorage().getUsername();
    if (!mounted) return;
    if (username != null && username.isNotEmpty) {
      _usernameController.text = username;
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _usernameFocus.dispose();
    _passwordFocus.dispose();
    _loginCancelToken?.cancel();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final authProvider = context.read<AuthProvider>();

    // Un solo login en vuelo. Sin esto, el "done" del teclado dispara un segundo
    // _handleLogin que cancela el primero: el operador veía un toast rojo de
    // "Petición cancelada." junto al verde de "Bienvenido". El botón ya está
    // protegido con isLoading, pero el onFieldSubmitted del campo de contraseña
    // no lo estaba, y esta guarda es la que cubre los dos caminos.
    if (authProvider.isLoading) return;

    if (!_formKey.currentState!.validate()) return;

    final cancelToken = CancelToken();
    _loginCancelToken = cancelToken;

    LoginResult result;
    try {
      result = await authProvider.login(
        _usernameController.text.trim(),
        _passwordController.text,
        cancelToken: cancelToken,
      );
    } finally {
      // Solo se libera si el token sigue siendo el nuestro: el de un login
      // posterior tiene que sobrevivir a este finally.
      if (identical(_loginCancelToken, cancelToken)) {
        _loginCancelToken = null;
      }
      cancelToken.cancel();
    }

    if (!mounted) return;

    // Una cancelación no es un error del operador: no se le muestra nada.
    if (result.cancelled) return;

    if (result.success) {
      unawaited(context.read<PersonaProvider>().loadFromCache());
      OverlayMessage.success(
        context,
        'Bienvenido, ${_usernameController.text}',
      );
      Navigator.of(context).pop(true);
    } else {
      OverlayMessage.error(context, result.error ?? 'Error al iniciar sesión');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final authProvider = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // El Form envuelve marca, formulario y footer para que la validación
            // siga funcionando; `spaceBetween` deja la marca arriba, el acceso
            // al centro y el pie al fondo. Si no entra, el scroll lo resuelve.
            const verticalPadding = 32.0 + 24.0;
            final minHeight = constraints.maxHeight > verticalPadding
                ? constraints.maxHeight - verticalPadding
                : 0.0;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: minHeight),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: SizedBox(
                            width: _formWidth,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildForm(),
                                const SizedBox(height: 24),
                                _buildLoginButton(authProvider),
                              ],
                            ),
                          ),
                        ),
                      ),
                      _buildFooter(colorScheme),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          width: 112,
          height: 112,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 18,
                offset: Offset(0, 6),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.asset(
            'assets/images/logo.png',
            width: 112,
            height: 112,
            fit: BoxFit.cover,
            semanticLabel: 'SIGA',
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          AppConstants.appName,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
            color: AppTheme.lightOnSurface,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        const Text(
          'Sistema de Gestión de Alimentación',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.2,
            color: _muted,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildForm() {
    final borde = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppTheme.dividerColor),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: _usernameController,
          focusNode: _usernameFocus,
          autofillHints: const [AutofillHints.username],
          textInputAction: TextInputAction.next,
          style: const TextStyle(fontSize: 16),
          decoration: InputDecoration(
            labelText: 'Usuario',
            hintText: 'Tu usuario',
            prefixIcon: const Icon(
              Icons.person_outline_rounded,
              color: AppTheme.textDescription,
            ),
            filled: true,
            fillColor: AppTheme.lightSurfaceMuted,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            border: borde,
            enabledBorder: borde,
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppTheme.primary, width: 1.8),
            ),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'El usuario es requerido';
            }
            if (value.trim().length < 3) {
              return 'El usuario debe tener al menos 3 caracteres';
            }
            return null;
          },
          onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _passwordController,
          focusNode: _passwordFocus,
          autofillHints: const [AutofillHints.password],
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.done,
          style: const TextStyle(fontSize: 16),
          decoration: InputDecoration(
            labelText: 'Contraseña',
            hintText: 'Tu contraseña',
            prefixIcon: const Icon(
              Icons.lock_outline_rounded,
              color: AppTheme.textDescription,
            ),
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword ? Icons.visibility_off : Icons.visibility,
                color: AppTheme.textDescription,
              ),
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
            ),
            filled: true,
            fillColor: AppTheme.lightSurfaceMuted,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            border: borde,
            enabledBorder: borde,
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppTheme.primary, width: 1.8),
            ),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'La contraseña es requerida';
            }
            if (value.trim().length < 4) {
              return 'La contraseña debe tener al menos 4 caracteres';
            }
            return null;
          },
          onFieldSubmitted: (_) => _handleLogin(),
        ),
      ],
    );
  }

  Widget _buildLoginButton(AuthProvider authProvider) {
    return FilledButton.icon(
      onPressed: authProvider.isLoading ? null : _handleLogin,
      icon: authProvider.isLoading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : const Icon(Icons.login_rounded, size: 20),
      label: Text(
        authProvider.isLoading ? 'Iniciando sesión...' : 'Iniciar sesión',
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
      style: FilledButton.styleFrom(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        elevation: 4,
        shadowColor: AppTheme.primary.withValues(alpha: 0.35),
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: const StadiumBorder(),
      ),
    );
  }

  Widget _buildFooter(ColorScheme colorScheme) {
    // Bloque de marca centrado bajo el formulario: acompaña la simetría del
    // login (logo, título y campos también van centrados).
    final estilo = Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(color: colorScheme.outlineVariant),
        const SizedBox(height: 12),
        Text(
          'Versión ${AppConstants.appVersion}',
          style: estilo,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          AppConstants.universidad,
          style: estilo,
          textAlign: TextAlign.center,
        ),
        Text(
          AppConstants.copyright,
          style: estilo,
          textAlign: TextAlign.center,
        ),
        Text(
          AppConstants.desarrolladoPor,
          style: estilo,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}