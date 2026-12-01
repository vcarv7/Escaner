import 'package:material_ui/material_ui.dart';
import 'app_theme.dart';
import 'app_typography.dart';

/// Tokens del rediseño de Configuración, tomados del mock Stitch
/// «SIGA - Ajustes».
///
/// Es deliberadamente local: no reemplaza [AppTheme] ni [ScannerTheme].
/// La familia tipográfica no se declara acá: todos los `Text` heredan la
/// Titillium del tema global.
class SettingsTheme {
  const SettingsTheme._();

  // Superficies
  /// Fondo de la pantalla: el fondo global de la app ([AppTheme.appBackground]).
  static const Color background = AppTheme.appBackground;
  static const Color card = Color(0xFFFFFFFF);
  static const Color cardBorder = Color(0xFFF5F5F5);
  static const Color panel = Color(0xFFFAFAFA);
  static const Color panelBorder = Color(0xFFF5F5F5);
  static const Color divider = Color(0xFFF5F5F5);
  static const Color track = Color(0xFFE5E5E5);

  // Texto (escala neutral de Tailwind)
  static const Color title = Color(0xFF262626);
  static const Color bodyStrong = Color(0xFF404040);
  static const Color body = Color(0xFF525252);
  // Gris tenue legible: 4.74:1 sobre blanco (AA para texto normal). El
  // neutral-400 del mock daba 2.5:1, insuficiente para operadores mayores.
  static const Color muted = Color(0xFF737373);
  static const Color ink = Color(0xFF171717);

  // Marca (brand del mock)
  static const Color brand = Color(0xFFC41230);
  static const Color brandDark = Color(0xFFA50E27);
  static const Color brandSoft = Color(0xFFFDF2F3);
  static const Color brandBorder = Color(0xFFF7CFD3);
  static const Color brandAccent = Color(0xFFF43F5E);

  // Estados
  static const Color success = Color(0xFF059669);
  static const Color successSoft = Color(0xFFECFDF5);
  static const Color successDot = Color(0xFF10B981);
  static const Color warning = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFFFBEB);
  static const Color danger = Color(0xFFB91C1C);
  static const Color dangerSoft = Color(0xFFFEF2F2);
  static const Color neutralSoft = Color(0xFFF5F5F5);

  // Bordes de controles
  static const Color optionBorder = Color(0xFFE5E5E5);
  static const Color optionDot = Color(0xFFD4D4D4);

  // Radios
  static const double radiusCard = 16;
  static const double radiusPanel = 12;
  static const double radiusChip = 12;
  static const double radiusVersion = 6;

  // Espaciado
  static const double pagePadding = 16;
  static const double sectionGap = 16;
  static const double sectionLabelGap = 6;
  static const double cardPadding = 16;

  // Sombra suave de las cards del mock
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x0A000000),
      blurRadius: 10,
      spreadRadius: -2,
      offset: Offset(0, 2),
    ),
    BoxShadow(
      color: Color(0x08000000),
      blurRadius: 3,
      spreadRadius: -1,
      offset: Offset(0, 1),
    ),
  ];

  // Tipografía (la familia la aporta el tema global)
  static const TextStyle sectionLabel = TextStyle(
    fontSize: AppTypography.caption,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.8,
    color: muted,
  );

  static const TextStyle cardTitle = TextStyle(
    fontSize: AppTypography.body,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.25,
    color: title,
  );

  static const TextStyle meta = TextStyle(
    fontSize: AppTypography.meta,
    height: 1.5,
    color: muted,
  );

  static const TextStyle metaStrong = TextStyle(
    fontSize: AppTypography.meta,
    height: 1.5,
    fontWeight: FontWeight.w500,
    color: body,
  );

  static const TextStyle metaCount = TextStyle(
    fontSize: AppTypography.meta,
    height: 1.5,
    fontWeight: FontWeight.w500,
    color: bodyStrong,
  );

  static const TextStyle panelLabel = TextStyle(
    fontSize: AppTypography.meta,
    fontWeight: FontWeight.w500,
    color: body,
  );

  static const TextStyle panelValue = TextStyle(
    fontSize: AppTypography.caption,
    fontWeight: FontWeight.w600,
    color: brand,
  );

  static const TextStyle option = TextStyle(
    fontSize: AppTypography.meta,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.1,
    color: body,
  );

  static const TextStyle optionSelected = TextStyle(
    fontSize: AppTypography.meta,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    color: brandDark,
  );

  static const TextStyle versionLabel = TextStyle(
    fontSize: AppTypography.body,
    fontWeight: FontWeight.w500,
    color: bodyStrong,
  );

  static const TextStyle versionValue = TextStyle(
    fontSize: AppTypography.meta,
    fontWeight: FontWeight.w600,
    color: ink,
  );

  static const TextStyle updateButton = TextStyle(
    fontSize: AppTypography.meta,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle legal = TextStyle(
    fontSize: AppTypography.caption,
    height: 1.25,
    color: muted,
  );

  static const TextStyle legalStrong = TextStyle(
    fontSize: AppTypography.caption,
    height: 1.25,
    fontWeight: FontWeight.w600,
    color: Color(0xFF737373),
  );
}
