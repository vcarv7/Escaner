import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

/// Calendario de mes embebido en el filtro de fecha.
///
/// En modo rango, el primer toque marca el inicio y el segundo el fin; si el
/// fin es anterior, el filtro los intercambia. En modo único, un toque
/// selecciona la fecha. No abre diálogos ni rutas: se dibuja dentro del
/// diálogo del filtro.
class FechaCalendario extends StatefulWidget {
  final bool rango;
  final DateTime? seleccion;
  final DateTime? inicio;
  final DateTime? fin;
  final DateTime? mesInicial;
  final DateTime firstDate;
  final DateTime lastDate;
  final ValueChanged<DateTime> onDia;

  const FechaCalendario({
    super.key,
    this.rango = false,
    this.seleccion,
    this.inicio,
    this.fin,
    this.mesInicial,
    required this.firstDate,
    required this.lastDate,
    required this.onDia,
  });

  @override
  State<FechaCalendario> createState() => _FechaCalendarioState();
}

class _FechaCalendarioState extends State<FechaCalendario> {
  late DateTime _mesVisible;

  @override
  void initState() {
    super.initState();
    _mesVisible = _mesDeInicio();
  }

  DateTime _mesDeInicio() {
    final base = widget.rango
        ? (widget.inicio ?? widget.fin ?? widget.mesInicial ?? DateTime.now())
        : (widget.seleccion ?? widget.mesInicial ?? DateTime.now());
    final mes = DateTime(base.year, base.month, 1);
    final minimo = DateTime(widget.firstDate.year, widget.firstDate.month, 1);
    final maximo = DateTime(widget.lastDate.year, widget.lastDate.month, 1);
    if (mes.isBefore(minimo)) return minimo;
    if (mes.isAfter(maximo)) return maximo;
    return mes;
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final dias = DateUtils.getDaysInMonth(_mesVisible.year, _mesVisible.month);
    final offset = DateUtils.firstDayOffset(
      _mesVisible.year,
      _mesVisible.month,
      localizations,
    );
    final celdas = ((offset + dias) / 7).ceil() * 7;
    final primerDiaSemana = localizations.firstDayOfWeekIndex;
    final diasSemana = List<String>.generate(
      7,
      (i) => localizations.narrowWeekdays[(i + primerDiaSemana) % 7],
    );

    final minimoMes = DateTime(
      widget.firstDate.year,
      widget.firstDate.month,
      1,
    );
    final maximoMes = DateTime(widget.lastDate.year, widget.lastDate.month, 1);
    final anterior = DateTime(_mesVisible.year, _mesVisible.month - 1, 1);
    final siguiente = DateTime(_mesVisible.year, _mesVisible.month + 1, 1);

    final inicio = widget.inicio == null
        ? null
        : DateUtils.dateOnly(widget.inicio!);
    final fin = widget.fin == null ? null : DateUtils.dateOnly(widget.fin!);

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: localizations.previousMonthTooltip,
                onPressed: anterior.isBefore(minimoMes)
                    ? null
                    : () => setState(() => _mesVisible = anterior),
                icon: const Icon(Icons.chevron_left, size: 20),
              ),
              Expanded(
                child: Text(
                  localizations.formatMonthYear(_mesVisible),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.lightOnSurface,
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: localizations.nextMonthTooltip,
                onPressed: siguiente.isAfter(maximoMes)
                    ? null
                    : () => setState(() => _mesVisible = siguiente),
                icon: const Icon(Icons.chevron_right, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              for (final dia in diasSemana)
                Expanded(
                  child: Center(
                    child: Text(
                      dia,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textDescription,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          GridView.builder(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: celdas,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 2,
              crossAxisSpacing: 2,
              childAspectRatio: 1,
            ),
            itemBuilder: (context, index) {
              final numero = index - offset + 1;
              if (numero < 1 || numero > dias) {
                return const SizedBox.shrink();
              }
              final dia = DateTime(_mesVisible.year, _mesVisible.month, numero);
              return _buildDia(
                context,
                localizations,
                dia: dia,
                inicio: inicio,
                fin: fin,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDia(
    BuildContext context,
    MaterialLocalizations localizations, {
    required DateTime dia,
    required DateTime? inicio,
    required DateTime? fin,
  }) {
    final hoy = DateUtils.dateOnly(DateTime.now());
    final deshabilitado =
        dia.isBefore(DateUtils.dateOnly(widget.firstDate)) ||
        dia.isAfter(DateUtils.dateOnly(widget.lastDate));
    final esInicio =
        widget.rango && inicio != null && DateUtils.isSameDay(dia, inicio);
    final esFin = widget.rango && fin != null && DateUtils.isSameDay(dia, fin);
    final esUnica =
        !widget.rango &&
        widget.seleccion != null &&
        DateUtils.isSameDay(dia, widget.seleccion);
    final seleccionado = esInicio || esFin || esUnica;
    final enRango =
        widget.rango &&
        inicio != null &&
        fin != null &&
        dia.isAfter(inicio) &&
        dia.isBefore(fin);
    final esHoy = DateUtils.isSameDay(dia, hoy);

    final fondo = seleccionado
        ? AppTheme.primary
        : (enRango ? AppTheme.primarySoft : null);
    final color = deshabilitado
        ? AppTheme.textDescription.withValues(alpha: 0.4)
        : seleccionado
        ? AppTheme.onPrimary
        : (enRango || esHoy)
        ? AppTheme.primary
        : AppTheme.lightOnSurface;

    return Semantics(
      button: !deshabilitado,
      enabled: !deshabilitado,
      selected: seleccionado,
      label: localizations.formatFullDate(dia),
      onTap: deshabilitado ? null : () => widget.onDia(dia),
      child: ExcludeSemantics(
        child: InkWell(
          onTap: deshabilitado ? null : () => widget.onDia(dia),
          customBorder: const CircleBorder(),
          child: Container(
            decoration: BoxDecoration(
              color: fondo,
              shape: BoxShape.circle,
              border: esHoy && fondo == null
                  ? Border.all(color: AppTheme.primary)
                  : null,
            ),
            alignment: Alignment.center,
            child: Text(
              '${dia.day}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: seleccionado || esHoy
                    ? FontWeight.w700
                    : FontWeight.w500,
                color: color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
