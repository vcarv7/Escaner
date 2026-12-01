import 'package:material_ui/material_ui.dart';

/// Diálogo genérico para una sección de filtro que aplica en vivo: el
/// contenido actualiza `SettingsProvider.filtro` por su cuenta y acá solo se
/// cierra con "Listo".
class FiltroSeccionDialog extends StatelessWidget {
  final String titulo;
  final Widget child;

  const FiltroSeccionDialog({
    super.key,
    required this.titulo,
    required this.child,
  });

  static Future<void> show(
    BuildContext context, {
    required String titulo,
    required Widget child,
  }) {
    return showDialog<void>(
      context: context,
      builder: (context) => FiltroSeccionDialog(titulo: titulo, child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        titulo,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
      ),
      contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
      content: SizedBox(
        width: double.maxFinite,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 420),
          child: SingleChildScrollView(child: child),
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Listo', style: TextStyle(fontSize: 16)),
        ),
      ],
    );
  }
}
