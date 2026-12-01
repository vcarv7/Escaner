import 'package:material_ui/material_ui.dart';
import 'app_typography.dart';

/// Tema SIGA.
///
/// Los tokens espejan el design system del frontend (`frontend-siga-preview`:
/// `tailwind.config.ts` + `globals.css`). Si un color cambia allá, actualizarlo
/// aquí: la app y la web deben verse igual.
///
/// La app es solo clara (como el frontend): no hay variante oscura.
class AppTheme {
  static const String fontFamily = 'TitilliumWeb';

  /// Alto de la barra superior. 64 (y no los 56 por defecto) porque el título
  /// de tres líneas (SIGA + evento + puerta) no cabe con el texto escalado.
  static const double appBarHeight = 64;

  // Principales
  static const Color primary = Color(0xFFCC092F);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primarySoft = Color(0xFFFDECEF);

  static const Color secondary = Color(0xFF3D3D3D);
  static const Color onSecondary = Color(0xFFFFFFFF);

  static const Color tertiary = Color(0xFFFFFFFF);
  static const Color onTertiary = Color(0xFF3D3D3D);

  // Estados y textos
  static const Color success = Color(0xFF00A63E);
  static const Color warning = Color(0xFFB26A00);
  static const Color textDescription = Color(0xFF999999);

  // Bordes
  static const Color borderCard = Color(0x80999999); // rgba(153,153,153,0.5)
  static const Color dividerColor = Color(0xFFE5E7EB);

  /// Fondo global de la app (#D0D0D0).
  ///
  /// Único origen del color de fondo: `scaffoldBackgroundColor`, los temas
  /// propios (scanner, ajustes) y el login apuntan aquí. Las superficies
  /// (tarjetas, paneles, AppBar, diálogos) siguen en blanco.
  static const Color appBackground = Color(0xFFD0D0D0);

  // Superficies
  static const Color lightBackground = appBackground;
  static const Color lightOnBackground = Color(0xFF3D3D3D);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightOnSurface = Color(0xFF3D3D3D);
  static const Color lightSurfaceMuted = Color(0xFFF6F7F8);

  static ThemeData getTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: fontFamily,
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: primary,
        onPrimary: onPrimary,
        secondary: secondary,
        onSecondary: onSecondary,
        tertiary: tertiary,
        onTertiary: onTertiary,
        surface: lightSurface,
        onSurface: lightOnSurface,
        surfaceContainerHighest: lightSurfaceMuted,
        error: Color(0xFFB00020),
        onError: Colors.white,
        outline: borderCard,
        outlineVariant: dividerColor,
      ),
      scaffoldBackgroundColor: lightBackground,
      textTheme: _buildTextTheme().apply(fontFamily: fontFamily),
      appBarTheme: AppBarTheme(
        backgroundColor: lightSurface,
        foregroundColor: primary,
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: appBarHeight,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: lightOnSurface,
          fontSize: AppTypography.title,
          fontWeight: FontWeight.w700,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: lightSurface,
        indicatorColor: primarySoft,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontFamily,
            color: selected ? lightOnSurface : textDescription,
            fontSize: AppTypography.meta,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(color: selected ? primary : secondary);
        }),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: onPrimary,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: lightSurface,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.all(Radius.circular(14)),
          side: const BorderSide(color: borderCard),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: lightSurface,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: lightOnSurface,
          fontSize: AppTypography.title,
          fontWeight: FontWeight.w700,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: lightSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: textDescription),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: textDescription),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFB00020)),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFB00020), width: 1.5),
        ),
      ),
      dividerTheme: const DividerThemeData(color: dividerColor, thickness: 1),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return Colors.grey[600];
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primary;
          return Colors.grey[300];
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );
  }

  static TextTheme _buildTextTheme() {
    final color = lightOnBackground;

    return TextTheme(
      displayLarge: TextStyle(
        fontSize: AppTypography.display,
        fontWeight: FontWeight.bold,
        color: color,
        letterSpacing: -0.5,
      ),
      displayMedium: TextStyle(
        fontSize: AppTypography.display,
        fontWeight: FontWeight.bold,
        color: color,
        letterSpacing: -0.25,
      ),
      displaySmall: TextStyle(
        fontSize: AppTypography.headline,
        fontWeight: FontWeight.bold,
        color: color,
      ),
      headlineLarge: TextStyle(
        fontSize: AppTypography.headline,
        fontWeight: FontWeight.w600,
        color: color,
      ),
      headlineMedium: TextStyle(
        fontSize: AppTypography.title,
        fontWeight: FontWeight.w600,
        color: color,
      ),
      headlineSmall: TextStyle(
        fontSize: AppTypography.title,
        fontWeight: FontWeight.w600,
        color: color,
      ),
      titleLarge: TextStyle(
        fontSize: AppTypography.body,
        fontWeight: FontWeight.w600,
        color: color,
      ),
      titleMedium: TextStyle(
        fontSize: AppTypography.meta,
        fontWeight: FontWeight.w600,
        color: color,
      ),
      titleSmall: TextStyle(
        fontSize: AppTypography.caption,
        fontWeight: FontWeight.w600,
        color: color,
      ),
      bodyLarge: TextStyle(
        fontSize: AppTypography.body,
        fontWeight: FontWeight.normal,
        color: color,
      ),
      bodyMedium: TextStyle(
        fontSize: AppTypography.meta,
        fontWeight: FontWeight.normal,
        color: color,
      ),
      bodySmall: TextStyle(
        fontSize: AppTypography.caption,
        fontWeight: FontWeight.normal,
        color: color.withValues(alpha: 0.7),
      ),
      labelLarge: TextStyle(
        fontSize: AppTypography.meta,
        fontWeight: FontWeight.w500,
        color: color,
      ),
      labelMedium: TextStyle(
        fontSize: AppTypography.caption,
        fontWeight: FontWeight.w500,
        color: color,
      ),
      labelSmall: TextStyle(
        fontSize: AppTypography.caption,
        fontWeight: FontWeight.w500,
        color: color.withValues(alpha: 0.7),
      ),
    );
  }
}
