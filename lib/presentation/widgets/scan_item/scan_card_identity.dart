import 'package:material_ui/material_ui.dart';
import '../../../core/theme/scanner_theme.dart';
import '../../../domain/entities/scan_record.dart';
import 'scan_avatar.dart';
import 'scan_item_constants.dart';
/// Identidad del registro en la tarjeta: avatar (foto o iniciales), nombre
/// según el estado, credencial (solapín/tarjeta) y categoría.
class ScanCardIdentity extends StatelessWidget {
  final ScanRecord record;
  final ScanStatus statusMostrado;

  const ScanCardIdentity({
    super.key,
    required this.record,
    required this.statusMostrado,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildAvatar(),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildNombre(statusMostrado),
              const SizedBox(height: 3),
              Row(
                children: [
                  Expanded(child: _buildCredencial()),
                  // En una tarjeta la categoría solo se conoce si su dueño
                  // está en el catálogo: sin el dato no se inventa "Externo".
                  if (!record.sinPersona &&
                      !(record.esTarjeta && record.categoriaResidente == null)) ...[
                    const SizedBox(width: 8),
                    _buildCategoria(),
                  ],
                ],
              ),
              if (record.tieneDatosTarjeta) ...[
                const SizedBox(height: 4),
                _buildTarjetaInfo(),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// Foto offline si hay persona; iniciales del nombre. Sin persona, se
  /// conserva el ícono por tipo (solapín/tarjeta) como fallback.
  Widget _buildAvatar() {
    final nombre = record.personaNombre?.trim();
    if (nombre != null && nombre.isNotEmpty) {
      return ScanAvatar(
        texto: nombre,
        semilla: record.code,
        personaId: record.personaId,
        tamano: ScanItemConstants.badgeIconSize,
      );
    }

    final isSolapine = record.type == ScanType.solapine;
    return Container(
      width: ScanItemConstants.badgeIconSize,
      height: ScanItemConstants.badgeIconSize,
      decoration: BoxDecoration(
        color: ScanItemColors.getBackgroundColor(isSolapine),
        shape: BoxShape.circle,
      ),
      child: Icon(
        isSolapine
            ? ScanItemConstants.getSolapineIcon()
            : ScanItemConstants.getTarjetaIcon(),
        color: ScanItemColors.getTypeColor(isSolapine),
        size: 26,
      ),
    );
  }

  Widget _buildNombre(ScanStatus statusMostrado) {
    if (statusMostrado == ScanStatus.reserved ||
        statusMostrado == ScanStatus.denied) {
      final nombre = record.personaNombre?.trim();
      if (nombre != null && nombre.isNotEmpty) {
        return Text(
          nombre,
          style: TextStyle(
            fontSize: ScanItemConstants.nombreFontSize,
            fontWeight: FontWeight.w700,
            height: 1.15,
            color: statusMostrado == ScanStatus.denied
                ? ScannerTheme.dangerFg
                : ScannerTheme.ink,
          ),
          overflow: TextOverflow.ellipsis,
          maxLines: 2,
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
      style: const TextStyle(
        fontSize: ScanItemConstants.nombreFontSize,
        fontWeight: FontWeight.w700,
        height: 1.15,
        color: ScannerTheme.warnFg,
      ),
      overflow: TextOverflow.ellipsis,
      maxLines: 1,
    );
  }

  /// Credencial del registro: "Solapín: X" o "Tarjeta: X" según el tipo.
  /// Lo que se muestra es el solapín PÚBLICO; el código escaneado (código de
  /// barras) nunca se muestra. Sin credencial visible se dice que no hay.
  Widget _buildCredencial() {
    final visible = record.credencialVisible;
    final texto = visible == null
        ? ScanItemConstants.sinCredencial
        : '${record.type == ScanType.tarjeta ? ScanItemConstants.tarjetaName : ScanItemConstants.solapineName}: $visible';

    return Text(
      texto,
      style: const TextStyle(
        fontSize: ScanItemConstants.infoFontSize,
        fontWeight: FontWeight.w500,
        color: ScannerTheme.inkSoft,
      ),
      overflow: TextOverflow.ellipsis,
      maxLines: 1,
    );
  }

  /// Datos propios de la tarjeta de alimentación, en una línea: estado, tipo y
  /// vencimiento. En un solapín no se dibuja nada.
  Widget _buildTarjetaInfo() {
    final texto = ScanItemConstants.descripcionTarjeta(record);
    if (texto == null) return const SizedBox.shrink();

    return Text(
      texto,
      key: const ValueKey('scan_card_tarjeta'),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: ScanItemConstants.infoFontSize,
        fontWeight: FontWeight.w600,
        color: ScannerTheme.inkSoft,
      ),
    );
  }

  Widget _buildCategoria() {
    // Ingreso manual fuera del catálogo: sin persona no hay categoría que
    // mostrar; la tarjeta queda solo con la credencial.
    if (record.sinPersona) return const SizedBox.shrink();

    final isInterno = record.categoriaResidente == 1;
    final fondo = isInterno ? ScannerTheme.neutralBg : ScannerTheme.warnBg;
    final borde = isInterno ? ScannerTheme.hairline : ScannerTheme.warnBorder;
    final color = isInterno ? ScannerTheme.neutralFg : ScannerTheme.warnFg;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borde),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isInterno) ...[
            const Icon(
              Icons.home_outlined,
              size: 13,
              color: ScannerTheme.neutralFg,
            ),
            const SizedBox(width: 3),
          ],
          Text(
            isInterno ? 'Interno' : 'Externo',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
