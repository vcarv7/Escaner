import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/evento.dart';
import '../../../domain/entities/scan_record.dart';
import '../../providers/scan_feedback_provider.dart';
import '../plan/plan_strip.dart';
import '../scan_item/scan_item_constants.dart';

/// Panel del escáner: último resultado (badge de decisión + identidad) y las
/// métricas del turno.
///
/// Es persistente: muestra el último escaneo hasta que llegue otro. En la
/// siguiente fase se le agrega el perfil expandible debajo.
class ScanResultPanel extends StatelessWidget {
  final Evento? evento;
  final String? puerta;
  final int consumidas;
  final ScanFeedbackEvent? ultimo;

  const ScanResultPanel({
    super.key,
    this.evento,
    this.puerta,
    required this.consumidas,
    this.ultimo,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _DecisionBadge(ultimo: ultimo),
              const SizedBox(height: 12),
              if (ultimo == null)
                _EmptyHint()
              else
                _Identity(ultimo: ultimo!),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (evento != null)
          PlanStrip(evento: evento, consumidas: consumidas, puerta: puerta),
        if (ultimo?.record != null) ...[
          const SizedBox(height: 4),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Divider(height: 20),
          ),
          _PersonProfile(record: ultimo!.record!),
        ],
        const SizedBox(height: 8),
      ],
    );
  }
}

class _DecisionBadge extends StatelessWidget {
  final ScanFeedbackEvent? ultimo;

  const _DecisionBadge({this.ultimo});

  @override
  Widget build(BuildContext context) {
    final evento = ultimo;

    final fondo = switch (evento?.tipo) {
      ScanFeedbackType.success => const Color(0xFFE8F5E9),
      ScanFeedbackType.error => const Color(0xFFFFEBEE),
      ScanFeedbackType.warning => const Color(0xFFFFF3E0),
      null => Colors.white,
    };
    final borde = switch (evento?.tipo) {
      ScanFeedbackType.success => const Color(0xFFA5D6A7),
      ScanFeedbackType.error => const Color(0xFFFFCDD2),
      ScanFeedbackType.warning => const Color(0xFFFFCC80),
      null => Theme.of(context).colorScheme.outlineVariant,
    };
    final color = switch (evento?.tipo) {
      ScanFeedbackType.success => const Color(0xFF1B5E20),
      ScanFeedbackType.error => const Color(0xFFB71C1C),
      ScanFeedbackType.warning => const Color(0xFFB26A00),
      null => Theme.of(context).colorScheme.onSurfaceVariant,
    };
    final icono = switch (evento?.tipo) {
      ScanFeedbackType.success => Icons.check_circle_rounded,
      ScanFeedbackType.error => Icons.block_rounded,
      ScanFeedbackType.warning => Icons.error_rounded,
      null => Icons.qr_code_scanner_rounded,
    };

    final titulo = switch (evento?.tipo) {
      ScanFeedbackType.success => 'ACCESO PERMITIDO',
      ScanFeedbackType.error =>
        'ACCESO DENEGADO · ${_motivo(evento?.titulo)}',
      ScanFeedbackType.warning => 'USUARIO INACTIVO',
      null => 'LISTO PARA ESCANEAR',
    };

    final pill = switch (evento?.tipo) {
      ScanFeedbackType.success =>
        evento?.record?.sinPersona == true ? 'REGISTRADO' : 'RESERVADO',
      ScanFeedbackType.warning => evento?.subtitulo ?? '',
      _ => '',
    };

    return Container(
      constraints: const BoxConstraints(minHeight: 46),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: fondo,
        border: Border.all(color: borde, width: 1.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icono, color: color, size: 26),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              titulo,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 15,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.2,
              ),
            ),
          ),
          if (pill.isNotEmpty) ...[
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  pill,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// "Acceso múltiple" → "MÚLTIPLE"; "Acceso múltiple y cruzado" →
  /// "MÚLTIPLE Y CRUZADO".
  static String _motivo(String? titulo) {
    final texto = (titulo ?? '').replaceFirst(
      RegExp('^Acceso ', caseSensitive: false),
      '',
    );
    return texto.toUpperCase();
  }
}

class _Identity extends StatelessWidget {
  final ScanFeedbackEvent ultimo;

  const _Identity({required this.ultimo});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final record = ultimo.record;
    final inactivo = ultimo.tipo == ScanFeedbackType.warning;

    final nombre = (record?.personaNombre ?? '').trim();
    final principal = nombre.isNotEmpty
        ? nombre
        : (record?.code ?? (inactivo ? (ultimo.subtitulo ?? '—') : '—'));

    final solapin = record?.personaSolapine ?? record?.code;
    final categoria = record == null || record.sinPersona
        ? null
        : (record.categoriaResidente == 1 ? 'Interno' : 'Externo');

    final meta = solapin != null
        ? 'Solapín: $solapin${categoria == null ? '' : ' · $categoria'}'
        : (inactivo ? 'Código fuera del catálogo' : '');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          principal,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            height: 1.15,
            color: colorScheme.onSurface,
          ),
        ),
        if (meta.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            meta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class _EmptyHint extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Text(
      'Escanea un solapín para ver el resultado',
      style: TextStyle(
        fontSize: 15,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// Perfil de la persona escaneada: se revela al expandir el panel. Por ahora
/// usa los datos del registro (sin foto); la foto llega en la fase 3.
class _PersonProfile extends StatelessWidget {
  final ScanRecord record;

  const _PersonProfile({required this.record});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final nombre = (record.personaNombre ?? '').trim();
    final iniciales = ScanItemConstants.inicialesDe(nombre);
    final area = (record.personaArea ?? '').trim();
    final ahora = DateTime.now();
    final intentos = record.eventos
        .where((e) => _mismoDia(e.timestamp, ahora))
        .toList()
      // Más reciente primero: lo último que pasó es lo que interesa.
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTheme.primarySoft,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colorScheme.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: iniciales.isEmpty
                    ? Icon(
                        Icons.person_outline_rounded,
                        size: 30,
                        color: colorScheme.primary,
                      )
                    : Text(
                        iniciales,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: colorScheme.primary,
                        ),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.sinPersona ? 'Ingreso manual' : 'Área',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.4,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      record.sinPersona
                          ? 'Sin datos en el catálogo'
                          : (area.isEmpty ? '—' : area),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'ACTIVIDAD DE HOY',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          if (intentos.isEmpty)
            Text(
              'Sin intentos registrados hoy',
              style: TextStyle(
                fontSize: 14,
                color: colorScheme.onSurfaceVariant,
              ),
            )
          else
            ...intentos.map((e) => _AttemptRow(intento: e)),
        ],
      ),
    );
  }

  static bool _mismoDia(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _AttemptRow extends StatelessWidget {
  final EventoScan intento;

  const _AttemptRow({required this.intento});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final denegado = intento.status == ScanStatus.denied;
    final color = denegado ? const Color(0xFFC62828) : AppTheme.success;
    final hora =
        '${intento.timestamp.hour.toString().padLeft(2, '0')}:'
        '${intento.timestamp.minute.toString().padLeft(2, '0')}';
    final puerta = intento.puerta == null ? '' : ' · ${intento.puerta}';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 44,
            child: Text(
              hora,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
          ),
          Expanded(
            child: Text(
              '${intento.evento.displayName}$puerta',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 14, color: colorScheme.onSurface),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            denegado ? 'Denegado' : 'Reservado',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
