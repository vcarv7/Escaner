import 'package:material_ui/material_ui.dart';

import '../../../core/theme/settings_theme.dart';

/// Píldora con radio de la tarjeta AL ESCANEAR.
///
/// Las tres opciones ocupan una sola fila, así que el chip toma el ancho que
/// le da su `Expanded` y apila el indicador sobre la etiqueta: en un móvil de
/// 320 dp cada chip recibe ~80 dp y el texto completo solo entra debajo del
/// punto. Conserva el alto mínimo de 56 dp para un objetivo táctil cómodo.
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
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Column(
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
                  const SizedBox(height: 6),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: isSelected
                        ? SettingsTheme.optionSelected
                        : SettingsTheme.option,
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
