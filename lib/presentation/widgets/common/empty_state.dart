import 'package:material_ui/material_ui.dart';

/// Estado vacío: solo título + subtítulo, sin icono.
///
/// Textos grandes para los operadores mayores: el título de 22 w700 y el
/// subtítulo de 16 son el ÚNICO mensaje de vacío de la lista.
class EmptyState extends StatelessWidget {
  final String title;
  final String subtitle;

  /// Versión para espacios chicos (panel del home): textos y padding menores.
  final bool compact;

  const EmptyState({
    super.key,
    required this.title,
    required this.subtitle,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: EdgeInsets.all(compact ? 16 : 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: compact ? 18 : 22,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: compact ? 4 : 8),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: compact ? 14 : 16,
                color: colorScheme.onSurface.withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
