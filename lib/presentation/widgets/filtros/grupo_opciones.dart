import 'package:material_ui/material_ui.dart';
import '../../../core/theme/app_theme.dart';

/// Cabecera de grupo con badge numerado, igual que los selectores de evento y
/// puerta: el filtro se ve igual para que el usuario lo reconozca.
class GrupoOpciones extends StatelessWidget {
  final String numero;
  final String titulo;
  final List<Widget> opciones;

  const GrupoOpciones({
    super.key,
    required this.numero,
    required this.titulo,
    required this.opciones,
  });

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.primarySoft,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: const BoxDecoration(
                color: AppTheme.primary,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  numero,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              titulo,
              style: const TextStyle(
                color: AppTheme.primary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    ];

    for (var i = 0; i < opciones.length; i++) {
      children.add(opciones[i]);
      if (i < opciones.length - 1) {
        children.add(const Divider(height: 1));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }
}

/// Fila de opción con checkbox (multiselección), al estilo de los selectores.
class OpcionFila extends StatelessWidget {
  final String label;
  final bool seleccionado;
  final VoidCallback onToggle;

  const OpcionFila({
    super.key,
    required this.label,
    required this.seleccionado,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onToggle,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
        child: Row(
          children: [
            Icon(
              seleccionado ? Icons.check_box : Icons.check_box_outline_blank,
              size: 26,
              color: seleccionado ? AppTheme.primary : AppTheme.textDescription,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontSize: 16),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
