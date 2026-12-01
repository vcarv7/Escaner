import 'package:material_ui/material_ui.dart';
import '../../../core/theme/scanner_theme.dart';
import '../../../domain/entities/evento.dart';
import '../../../domain/entities/scan_record.dart';
import 'scan_card_events.dart';
import 'scan_card_footer.dart';
import 'scan_card_identity.dart';
import 'scan_item_constants.dart';

/// Tarjeta de un registro escaneado: identidad, eventos del día y pie con
/// fecha/estado. Cada sección vive en su propio widget.
///
/// Usa los tokens del rediseño (ScannerTheme): blanco, radio 16, borde
/// hairline y sombra suave, igual que las cards del Cajero y Configuración.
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
    final screenWidth = MediaQuery.of(context).size.width;

    // Referencia: el escaneo que matchea el filtro completo (fecha + evento +
    // puerta), ya resuelto por la lista. Sin ese dato, se resuelve acá con el
    // último intento de los eventos filtrados (o el global sin filtro).
    final ref =
        referencia ??
        record.ultimoIntentoPara(eventosFiltrados) ??
        (record.eventos.isEmpty ? null : record.eventos.last);
    final statusMostrado = ref?.status ?? record.status;

    final card = Semantics(
      container: true,
      label: ScanItemConstants.scanSemanticsLabel(
        record: record,
        statusMostrado: statusMostrado,
        referencia: ref,
        eventosFiltrados: eventosFiltrados,
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: ScanItemConstants.cardMargin),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(ScannerTheme.radiusCard),
          border: Border.all(color: ScannerTheme.hairline),
          boxShadow: ScannerTheme.cardShadow,
        ),
        child: Padding(
          padding: const EdgeInsets.all(ScanItemConstants.cardPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ScanCardIdentity(record: record, statusMostrado: statusMostrado),
              const SizedBox(height: 10),
              ScanCardEvents(
                record: record,
                referencia: ref,
                eventosFiltrados: eventosFiltrados,
              ),
              const SizedBox(height: 8),
              ScanCardFooter(
                record: record,
                statusMostrado: statusMostrado,
                ref: ref,
                eventosFiltrados: eventosFiltrados,
              ),
            ],
          ),
        ),
      ),
    );

    if (screenWidth > 600) {
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: card,
        ),
      );
    }

    return card;
  }
}
