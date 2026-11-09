import 'package:flutter/material.dart';

import '../../../core/theme/settings_theme.dart';

/// Píldora con radio de la tarjeta AL ESCANEAR.
///
/// Conserva el estilo del mock; el alto mínimo de 44 dp mantiene un objetivo
/// táctil cómodo para los operadores.
class FeedbackOptionChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const FeedbackOptionChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: isSelected
            ? SettingsTheme.brandSoft.withValues(alpha: 0.4)
            : SettingsTheme.panel.withValues(alpha: 0.4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SettingsTheme.radiusChip),
          side: BorderSide(
            color: isSelected
                ? SettingsTheme.brandBorder
                : SettingsTheme.optionBorder.withValues(alpha: 0.8),
            width: isSelected ? 1.2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              // 124 × 2 + 8 de separación = 256: el ancho interno de la
              // card a 320 dp, con la escala 1.18 de la app.
              minWidth: 110,
              maxWidth: 124,
              minHeight: 44,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected
                          ? SettingsTheme.card
                          : Colors.transparent,
                      border: Border.all(
                        color: isSelected
                            ? SettingsTheme.brand
                            : SettingsTheme.optionDot,
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSelected
                              ? SettingsTheme.brand
                              : Colors.transparent,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: isSelected
                          ? SettingsTheme.optionSelected
                          : SettingsTheme.option,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
