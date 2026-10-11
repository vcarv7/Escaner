import 'package:flutter/material.dart';
import '../../../domain/entities/evento.dart';
import '../../../domain/entities/scan_record.dart';
import 'scan_item_constants.dart';

class ScanRecordCard extends StatelessWidget {
  final ScanRecord record;

  /// Eventos activos en el filtro de la lista. Con la lista vacía la tarjeta
  /// muestra el último intento global (comportamiento sin filtro).
  final List<Evento> eventosFiltrados;

  /// Escaneo de referencia ya resuelto por el filtro completo (fecha + evento
  /// + puerta). Si es null, la tarjeta lo resuelve por su cuenta.
  final EventoScan? referencia;

  const ScanRecordCard({
    super.key,
    required this.record,
    this.eventosFiltrados = const [],
    this.referencia,
  });

  @override
  Widget build(BuildContext context) {
    final isSolapine = record.type == ScanType.solapine;
    final screenWidth = MediaQuery.of(context).size.width;

    // Referencia: el escaneo que matchea el filtro completo (fecha + evento +
    // puerta), ya resuelto por la lista. Sin ese dato, se resuelve acá con el
    // último intento de los eventos filtrados (o el global sin filtro).
    final ref = referencia ??
        record.ultimoIntentoPara(eventosFiltrados) ??
        (record.eventos.isEmpty ? null : record.eventos.last);
    final statusMostrado = ref?.status ?? record.status;

    final card = Semantics(
      container: true,
      label: _buildSemanticsLabel(statusMostrado, ref),
      child: Card(
        margin: const EdgeInsets.only(bottom: ScanItemConstants.cardMargin),
        child: Padding(
          padding: const EdgeInsets.all(ScanItemConstants.cardPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _buildBadge(isSolapine),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildNombre(statusMostrado),
                        const SizedBox(height: 4),
                        _buildSolapin(),
                        const SizedBox(height: 6),
                        _buildCategoria(),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildEventos(context, ref),
              const SizedBox(height: 8),
              _buildBadgeRow(context, statusMostrado, ref),
            ],
          ),
        ),
      ),
    );

    if (screenWidth > 600) {
      return ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: card,
      );
    }

    return card;
  }

  String _buildSemanticsLabel(ScanStatus statusMostrado, EventoScan? referencia) {
    final statusText = _statusLabel(statusMostrado);
    final categoriaText = record.categoriaResidente == 1 ? 'Interno' : 'Externo';

    final denegados = referencia == null
        ? const <IntentoDenegado>[]
        : record.denegadosDelDia(referencia, filtro: eventosFiltrados);

    final partes = <String>[
      for (final denegado in denegados)
        '${denegado.evento.displayName} denegado ${denegado.veces} '
            '${denegado.veces == 1 ? 'vez' : 'veces'}',
    ];
    if (referencia != null &&
        !denegados.any((d) => d.evento == referencia.evento)) {
      partes.add(referencia.evento.displayName);
    }

    final eventosText = partes.isEmpty ? '' : ', ${partes.join(', ')}';
    return '${record.personaNombre ?? statusText}, solapín ${record.personaSolapine ?? record.code}, $categoriaText$eventosText, $statusText';
  }

  Widget _buildNombre(ScanStatus statusMostrado) {
    if (statusMostrado == ScanStatus.reserved || statusMostrado == ScanStatus.denied) {
      if (record.personaNombre != null) {
        return Text(
          record.personaNombre!,
          style: TextStyle(
            fontSize: ScanItemConstants.nombreFontSize,
            fontWeight: FontWeight.w600,
            color: statusMostrado == ScanStatus.denied
                ? ScanItemColors.denied
                : null,
          ),
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
        );
      }
      return const SizedBox.shrink();
    }

    // `inactive` = código fuera del catálogo (el sync baja solo activos): se
    // muestra como "Usuario Inactivo". `notReserved` es legacy: no se asigna.
    final label = statusMostrado == ScanStatus.inactive
        ? 'Usuario Inactivo'
        : 'No Reservado';

    return Text(
      label,
      style: TextStyle(
        fontSize: ScanItemConstants.nombreFontSize,
        fontWeight: FontWeight.w600,
        color: Colors.orange.shade800,
      ),
      overflow: TextOverflow.ellipsis,
      maxLines: 1,
    );
  }

  Widget _buildSolapin() {
    if (record.personaSolapine != null) {
      return Text(
        'Solapín: ${record.personaSolapine}',
        style: TextStyle(
          fontSize: ScanItemConstants.infoFontSize,
          color: Colors.grey.shade700,
        ),
        overflow: TextOverflow.ellipsis,
        maxLines: 1,
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildCategoria() {
    final isInterno = record.categoriaResidente == 1;
    final color = isInterno ? Colors.blue : Colors.orange;
    final bgColor = isInterno ? Colors.blue.shade50 : Colors.orange.shade50;
    final label = isInterno ? 'Interno' : 'Externo';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  /// Muestra lo que importa al operador: los eventos denegados del día con su
  /// contador ("pasó ×N") y el intento de referencia (el último del filtro, o
  /// el último global sin filtro). El acumulado completo sigue en el Excel y
  /// en la papelera.
  Widget _buildEventos(BuildContext context, EventoScan? referencia) {
    if (record.eventos.isEmpty || referencia == null) {
      return const SizedBox.shrink();
    }

    final denegados =
        record.denegadosDelDia(referencia, filtro: eventosFiltrados);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final denegado in denegados)
          _buildEventoRow(
            context,
            evento: denegado.evento,
            puerta: denegado.ultimo.puerta,
            denegado: true,
          ),
        if (!denegados.any((d) => d.evento == referencia.evento))
          _buildEventoRow(
            context,
            evento: referencia.evento,
            puerta: referencia.puerta,
            denegado: referencia.status == ScanStatus.denied,
          ),
      ],
    );
  }

  Widget _buildEventoRow(
    BuildContext context, {
    required Evento evento,
    String? puerta,
    required bool denegado,
  }) {
    final color = denegado ? Colors.red.shade700 : Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(
            denegado ? Icons.block : Icons.restaurant,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              evento.displayName,
              style: TextStyle(
                fontSize: ScanItemConstants.infoFontSize,
                color: color,
                decoration: denegado ? TextDecoration.lineThrough : null,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          if (puerta != null) ...[
            const SizedBox(width: 8),
            Icon(
              Icons.door_front_door,
              size: 16,
              color: Colors.grey.shade600,
            ),
            const SizedBox(width: 4),
            Text(
              puerta,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBadgeRow(
    BuildContext context,
    ScanStatus statusMostrado,
    EventoScan? ref,
  ) {
    return Row(
      children: [
        Text(
          // La fecha es la del escaneo de referencia (el que matchea el
          // filtro); sin él, la última actividad del registro.
          ScanItemConstants.formatDate(ref?.timestamp ?? record.ultimoEscaneo),
          style: const TextStyle(fontSize: ScanItemConstants.infoFontSize),
        ),
        const SizedBox(width: 12),
        _buildStatusBadge(statusMostrado, ref),
      ],
    );
  }

  Widget _buildStatusBadge(ScanStatus statusMostrado, EventoScan? ref) {
    if (statusMostrado == ScanStatus.notReserved ||
        statusMostrado == ScanStatus.inactive) {
      return const SizedBox.shrink();
    }

    final (bgColor, textColor, baseText) = switch (statusMostrado) {
      ScanStatus.reserved => (Colors.green.shade100, Colors.green.shade800, 'Reservado'),
      ScanStatus.inactive => (Colors.orange.shade100, Colors.orange.shade800, 'Usuario Inactivo'),
      ScanStatus.denied => (Colors.red.shade100, Colors.red.shade800, 'Acceso Denegado'),
      ScanStatus.notReserved => (Colors.green.shade100, Colors.green.shade800, 'Reservado'),
    };

    // En denegado el badge grande lleva cuántas veces se denegó el evento de
    // referencia ese día (sin contar el primer pase válido): ×1 en el primero.
    var texto = baseText;
    if (statusMostrado == ScanStatus.denied && ref != null) {
      final veces = _vecesDenegado(ref);
      if (veces > 0) {
        texto = '$baseText ×$veces';
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        texto,
        style: TextStyle(
          color: textColor,
          fontSize: ScanItemConstants.badgeFontSize,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  /// Intentos denegados del evento de [ref] ese día. 0 si no hay entrada
  /// (dato viejo sin `status` por evento, por ejemplo).
  int _vecesDenegado(EventoScan ref) {
    final denegados = record.denegadosDelDia(ref, filtro: eventosFiltrados);
    for (final denegado in denegados) {
      if (denegado.evento == ref.evento) return denegado.veces;
    }
    return 0;
  }

  String _statusLabel(ScanStatus statusMostrado) {
    return switch (statusMostrado) {
      ScanStatus.reserved => 'Reservado',
      ScanStatus.inactive => 'Usuario Inactivo',
      ScanStatus.denied => 'Acceso Denegado',
      ScanStatus.notReserved => 'No reservado',
    };
  }

  Widget _buildBadge(bool isSolapine) {
    final bgColor = ScanItemColors.getBackgroundColor(isSolapine);
    final color = ScanItemColors.getTypeColor(isSolapine);
    final badgeSize = ScanItemConstants.badgeIconSize;
    final iniciales = ScanItemConstants.inicialesDe(record.personaNombre ?? '');

    return Container(
      width: badgeSize,
      height: badgeSize,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: iniciales.isEmpty
          // Sin nombre (defensivo): icono por tipo.
          ? Icon(
              isSolapine
                  ? ScanItemConstants.getSolapineIcon()
                  : ScanItemConstants.getTarjetaIcon(),
              color: color,
              size: 28,
            )
          // Con nombre: iniciales ("Victor Cardoso" → "VC").
          : Center(
              child: Text(
                iniciales,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
    );
  }
}