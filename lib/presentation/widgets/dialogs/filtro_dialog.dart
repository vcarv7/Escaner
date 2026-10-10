import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/evento.dart';
import '../../../domain/entities/puerta.dart';
import '../../providers/settings_provider.dart';
import '../overlay/overlay_message.dart';

class FiltroDialog extends StatefulWidget {
  final FiltroData filtroInicial;

  const FiltroDialog({super.key, required this.filtroInicial});

  static Future<FiltroData?> show(BuildContext context, FiltroData filtroInicial) async {
    return showDialog<FiltroData>(
      context: context,
      builder: (context) => FiltroDialog(filtroInicial: filtroInicial),
    );
  }

  @override
  State<FiltroDialog> createState() => _FiltroDialogState();
}

class _FiltroDialogState extends State<FiltroDialog> {
  late TipoRangoFecha _tipoRango;
  late DateTime _fechaUnica;
  late RangoPredefinido _predefinido;
  late DateTime? _fechaInicio;
  late DateTime? _fechaFin;
  final Set<Evento> _eventosSeleccionados = {};
  final Set<String> _puertasSeleccionadas = {};

  @override
  void initState() {
    super.initState();
    _tipoRango = widget.filtroInicial.tipoRango;
    _fechaUnica = widget.filtroInicial.fecha;
    _predefinido = widget.filtroInicial.predefinido;
    _fechaInicio = widget.filtroInicial.fechaInicio;
    _fechaFin = widget.filtroInicial.fechaFin;
    _eventosSeleccionados.addAll(widget.filtroInicial.eventos);
    _puertasSeleccionadas.addAll(widget.filtroInicial.puertas);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Filtrar Lista'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTipoRangoSelector(),
            const SizedBox(height: 16),
            _buildFechaSelector(),
            const SizedBox(height: 16),
            _buildEventosSelector(),
            const SizedBox(height: 16),
            _buildPuertasSelector(),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _limpiarFiltro,
          child: const Text('Limpiar', style: TextStyle(fontSize: 15)),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar', style: TextStyle(fontSize: 15)),
        ),
        FilledButton(
          onPressed: _aplicarFiltro,
          child: const Text('Aplicar', style: TextStyle(fontSize: 15)),
        ),
      ],
    );
  }

  Widget _buildTipoRangoSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Tipo de fecha:', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Única'),
              selected: _tipoRango == TipoRangoFecha.unico,
              onSelected: (selected) {
                if (selected) setState(() => _tipoRango = TipoRangoFecha.unico);
              },
            ),
            ChoiceChip(
              label: const Text('Predefinido'),
              selected: _tipoRango == TipoRangoFecha.predefinido,
              onSelected: (selected) {
                if (selected) setState(() => _tipoRango = TipoRangoFecha.predefinido);
              },
            ),
            ChoiceChip(
              label: const Text('Rango'),
              selected: _tipoRango == TipoRangoFecha.personalizado,
              onSelected: (selected) {
                if (selected) setState(() => _tipoRango = TipoRangoFecha.personalizado);
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFechaSelector() {
    switch (_tipoRango) {
      case TipoRangoFecha.unico:
        return _buildFechaUnica();
      case TipoRangoFecha.predefinido:
        return _buildPredefinido();
      case TipoRangoFecha.personalizado:
        return _buildRangoPersonalizado();
    }
  }

  Widget _buildFechaUnica() {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: const Text('Fecha'),
      subtitle: Text('${_fechaUnica.day}/${_fechaUnica.month}/${_fechaUnica.year}'),
      trailing: const Icon(Icons.calendar_today),
      onTap: _seleccionarFechaUnica,
    );
  }

  Widget _buildPredefinido() {
    return DropdownButton<RangoPredefinido>(
      value: _predefinido,
      isExpanded: true,
      items: const [
        DropdownMenuItem(value: RangoPredefinido.hoy, child: Text('Hoy')),
        DropdownMenuItem(value: RangoPredefinido.ayer, child: Text('Ayer')),
        DropdownMenuItem(value: RangoPredefinido.ultimos7, child: Text('Últimos 7 días')),
        DropdownMenuItem(value: RangoPredefinido.ultimos30, child: Text('Últimos 30 días')),
        DropdownMenuItem(value: RangoPredefinido.estaSemana, child: Text('Esta semana')),
        DropdownMenuItem(value: RangoPredefinido.esteMes, child: Text('Este mes')),
      ],
      onChanged: (value) {
        if (value != null) setState(() => _predefinido = value);
      },
    );
  }

  Widget _buildRangoPersonalizado() {
    return Row(
      children: [
        Expanded(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Inicio', style: TextStyle(fontSize: 12)),
            subtitle: Text(_fechaInicio != null 
                ? '${_fechaInicio!.day}/${_fechaInicio!.month}/${_fechaInicio!.year}' 
                : 'Seleccionar'),
            trailing: const Icon(Icons.calendar_today, size: 20),
            onTap: () => _seleccionarFecha(true),
          ),
        ),
        const Text(' - '),
        Expanded(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Fin', style: TextStyle(fontSize: 12)),
            subtitle: Text(_fechaFin != null 
                ? '${_fechaFin!.day}/${_fechaFin!.month}/${_fechaFin!.year}' 
                : 'Seleccionar'),
            trailing: const Icon(Icons.calendar_today, size: 20),
            onTap: () => _seleccionarFecha(false),
          ),
        ),
      ],
    );
  }

  Widget _buildEventosSelector() {
    final sencillos = Evento.values.where((e) => !e.esDoble).toList();
    final dobles = Evento.values.where((e) => e.esDoble).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Eventos:',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        const SizedBox(height: 8),
        _buildGrupo(
          numero: '1',
          titulo: 'Sencillo',
          opciones: sencillos.map(_buildOpcionEvento).toList(),
        ),
        const SizedBox(height: 12),
        _buildGrupo(
          numero: '2',
          titulo: 'Doble',
          opciones: dobles.map(_buildOpcionEvento).toList(),
        ),
        const SizedBox(height: 4),
        const Text(
          'Sin selección = todos',
          style: TextStyle(fontSize: 12, color: AppTheme.textDescription),
        ),
      ],
    );
  }

  Widget _buildPuertasSelector() {
    final complejos = PuertaService.complejos;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Puertas:',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < complejos.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _buildGrupo(
            numero: '${i + 1}',
            titulo: complejos[i],
            opciones: PuertaService.getPuertasPorComplejo(complejos[i])
                .map((p) => _buildOpcionPuerta(p.numero))
                .toList(),
          ),
        ],
        const SizedBox(height: 4),
        const Text(
          'Sin selección = todos',
          style: TextStyle(fontSize: 12, color: AppTheme.textDescription),
        ),
      ],
    );
  }

  /// Misma cabecera rosa con badge numerado que los selectores de evento y
  /// puerta: el filtro se ve igual para que el usuario lo reconozca.
  Widget _buildGrupo({
    required String numero,
    required String titulo,
    required List<Widget> opciones,
  }) {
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
                    fontSize: 15,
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
                fontSize: 17,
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

  Widget _buildOpcionEvento(Evento evento) {
    return _buildOpcion(
      label: evento.displayName,
      seleccionado: _eventosSeleccionados.contains(evento),
      onToggle: () => setState(() {
        if (_eventosSeleccionados.contains(evento)) {
          _eventosSeleccionados.remove(evento);
        } else {
          _eventosSeleccionados.add(evento);
        }
      }),
    );
  }

  Widget _buildOpcionPuerta(String puerta) {
    return _buildOpcion(
      label: puerta,
      seleccionado: _puertasSeleccionadas.contains(puerta),
      onToggle: () => setState(() {
        if (_puertasSeleccionadas.contains(puerta)) {
          _puertasSeleccionadas.remove(puerta);
        } else {
          _puertasSeleccionadas.add(puerta);
        }
      }),
    );
  }

  /// Fila igual a la de los selectores, con checkbox porque aquí se puede
  /// elegir más de uno.
  Widget _buildOpcion({
    required String label,
    required bool seleccionado,
    required VoidCallback onToggle,
  }) {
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

  Future<void> _seleccionarFechaUnica() async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: _fechaUnica,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (fecha != null) {
      setState(() => _fechaUnica = fecha);
    }
  }

  Future<void> _seleccionarFecha(bool isInicio) async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: isInicio ? (_fechaInicio ?? DateTime.now()) : (_fechaFin ?? DateTime.now()),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (fecha != null) {
      setState(() {
        if (isInicio) {
          _fechaInicio = fecha;
        } else {
          _fechaFin = fecha;
        }
      });
    }
  }

  void _limpiarFiltro() {
    final settings = context.read<SettingsProvider>();
    settings.setFiltro(FiltroData(fecha: DateTime.now()));
    Navigator.of(context).pop();
  }

  void _aplicarFiltro() {
    // "Rango" sin ninguna fecha filtraría la lista entera a vacío: mejor
    // bloquear con un aviso que aplicar un filtro fantasma.
    if (_tipoRango == TipoRangoFecha.personalizado &&
        _fechaInicio == null &&
        _fechaFin == null) {
      OverlayMessage.warning(context, 'Selecciona al menos una fecha');
      return;
    }

    // Validar y normalizar rango personalizado.
    DateTime? inicio = _fechaInicio;
    DateTime? fin = _fechaFin;
    if (_tipoRango == TipoRangoFecha.personalizado &&
        inicio != null && fin != null && inicio.isAfter(fin)) {
      final tmp = inicio;
      inicio = fin;
      fin = tmp;
    }
    final filtro = FiltroData(
      fecha: _fechaUnica,
      tipoRango: _tipoRango,
      predefinido: _tipoRango == TipoRangoFecha.predefinido ? _predefinido : RangoPredefinido.hoy,
      fechaInicio: _tipoRango == TipoRangoFecha.personalizado ? inicio : null,
      fechaFin: _tipoRango == TipoRangoFecha.personalizado ? fin : null,
      eventos: _eventosSeleccionados.toList(),
      puertas: _puertasSeleccionadas.toList(),
    );
    final settings = context.read<SettingsProvider>();
    settings.setFiltro(filtro);
    Navigator.of(context).pop(filtro);
  }
}