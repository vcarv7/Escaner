import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart' as app_date;
import '../../../domain/entities/scan_record.dart';

class ScanItemColors {
  static const Color solapine = AppTheme.primary;

  /// Azul de la paleta SIGA (chart-1). Antes era `AppTheme.secondary`, que
  /// ahora es el gris de marca: sin este color propio, "Tarjeta" perdería su
  /// identidad frente a "Solapín".
  static const Color tarjeta = Color(0xFF3B82F6);

  static const Color duplicate = Color(0xFFB71C1C);
  static const Color duplicateBackground = Color(0x33B71C1C);

  static const Color denied = Color(0xFFB71C1C);
  static const Color inactive = Color(0xFFFF9800);

  static const Color solapineBackground = Color(0x1ACC092F);
  static const Color tarjetaBackground = Color(0x1A3B82F6);

  static Color getTypeColor(bool isSolapine) {
    return isSolapine ? solapine : tarjeta;
  }

  static Color getBackgroundColor(bool isSolapine) {
    return isSolapine ? solapineBackground : tarjetaBackground;
  }
}

class ScanItemConstants {
  static const String solapineLabel = 'S';
  static const String tarjetaLabel = 'T';

  static const String solapineName = 'Solapín';
  static const String tarjetaName = 'Tarjeta';
  static const String solapinesPlural = 'Solapines';
  static const String tarjetasPlural = 'Tarjetas';

  static const double cardMargin = 10.0;
  static const double avatarRadius = 20.0;

  static const double nombreFontSize = 20.0;
  static const double infoFontSize = 16.0;
  static const double badgeFontSize = 14.0;
  static const double cardPadding = 20.0;
  static const double badgeIconSize = 56.0;

  static IconData getSolapineIcon() => Icons.tag;
  static IconData getTarjetaIcon() => Icons.credit_card;

  /// Iniciales para el badge: primera letra de cada palabra, mayúsculas,
  /// máximo 2 ("Victor Cardoso" → "VC"). Vacío si no hay nombre.
  static String inicialesDe(String nombre) {
    final partes = nombre
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (partes.isEmpty) return '';
    final iniciales = partes.map((p) => p[0]).join().toUpperCase();
    return iniciales.length > 2 ? iniciales.substring(0, 2) : iniciales;
  }

  /// Máximo de tarjetas visibles en el home: solo los últimos escaneos.
  static const int maxEscaneosVisibles = 3;

  /// Los [n] escaneos más recientes, en el orden del toggle ([descendente]
  /// = más nuevo primero). El resto queda fuera de la vista pero sigue en los
  /// registros (exportar, papelera, filtros).
  static List<ScanRecord> ultimosN(
    List<ScanRecord> records,
    int n, {
    required bool descendente,
  }) {
    final recientes = List<ScanRecord>.from(records)
      ..sort((a, b) => b.ultimoEscaneo.compareTo(a.ultimoEscaneo));
    final top = recientes.take(n).toList();
    return descendente ? top : top.reversed.toList();
  }

  static String formatDate(DateTime date) => app_date.DateUtils.formatDate(date);

  static String getCountText(int solapineCount, int tarjetaCount) {
    final solapinText = solapineCount == 1 ? solapineName : solapinesPlural;
    final tarjetaText = tarjetaCount == 1 ? tarjetaName : tarjetasPlural;

    if (solapineCount == 0 && tarjetaCount == 0) return 'Sin resultados';
    if (solapineCount == 0) return '$tarjetaCount $tarjetaText';
    if (tarjetaCount == 0) return '$solapineCount $solapinText';
    return '$solapineCount $solapinText y $tarjetaCount $tarjetaText';
  }
}