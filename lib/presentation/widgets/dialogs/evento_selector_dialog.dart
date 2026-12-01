import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/evento.dart';
import '../../providers/evento_provider.dart';

class EventoSelectorDialog extends StatefulWidget {
  /// Evento activo que se muestra marcado al abrir.
  final Evento? initialEvento;

  const EventoSelectorDialog({super.key, this.initialEvento});

  static Future<Evento?> show(BuildContext context) async {
    final actual = context.read<EventoProvider>().eventoActual;
    return showDialog<Evento>(
      context: context,
      barrierDismissible: true,
      builder: (_) => EventoSelectorDialog(initialEvento: actual),
    );
  }

  @override
  State<EventoSelectorDialog> createState() => _EventoSelectorDialogState();
}

class _EventoSelectorDialogState extends State<EventoSelectorDialog> {
  Evento? _eventoSeleccionado;

  @override
  void initState() {
    super.initState();
    _eventoSeleccionado = widget.initialEvento;
  }

  @override
  Widget build(BuildContext context) {
    final sencillos = Evento.values.where((e) => !e.esDoble).toList();
    final dobles = Evento.values.where((e) => e.esDoble).toList();

    return AlertDialog(
      titlePadding: const EdgeInsets.only(top: 16, left: 24, right: 12),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Evento',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 22),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildGrupo(numero: '1', titulo: 'Sencillo', eventos: sencillos),
              const SizedBox(height: 20),
              _buildGrupo(numero: '2', titulo: 'Doble', eventos: dobles),
            ],
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar', style: TextStyle(fontSize: 16)),
        ),
        FilledButton(
          onPressed: _eventoSeleccionado != null ? _confirmar : null,
          child: const Text('Aceptar', style: TextStyle(fontSize: 16)),
        ),
      ],
    );
  }

  void _confirmar() {
    context.read<EventoProvider>().seleccionarEvento(_eventoSeleccionado!);
    Navigator.of(context).pop(_eventoSeleccionado);
  }

  Widget _buildGrupo({
    required String numero,
    required String titulo,
    required List<Evento> eventos,
  }) {
    final children = <Widget>[
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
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

    for (var i = 0; i < eventos.length; i++) {
      children.add(_buildOpcion(eventos[i]));
      if (i < eventos.length - 1) {
        children.add(const Divider(height: 1));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    );
  }

  Widget _buildOpcion(Evento evento) {
    final seleccionado = _eventoSeleccionado == evento;
    return InkWell(
      onTap: () => setState(() => _eventoSeleccionado = evento),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
        child: Row(
          children: [
            Icon(
              seleccionado
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
              size: 26,
              color: seleccionado ? AppTheme.primary : AppTheme.textDescription,
            ),
            const SizedBox(width: 12),
            Text(evento.displayName, style: const TextStyle(fontSize: 16)),
          ],
        ),
      ),
    );
  }
}
