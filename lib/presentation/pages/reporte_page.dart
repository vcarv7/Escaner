import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/scan_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/filtros/filtro_evento_puerta_section.dart';
import '../widgets/filtros/filtro_fecha_section.dart';
import '../widgets/solapines_list.dart';

/// Página Reporte: filtros en vivo (fecha; evento y puerta) y la lista
/// completa de resultados en todo el cuerpo, sin el tope de 3 del escáner.
/// El FAB de exportar lo provee `HomePage`.
class ReportePage extends StatelessWidget {
  const ReportePage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final filtro = settings.filtro;
    final scanProvider = context.watch<ScanProvider>();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isLargeScreen = constraints.maxWidth > 600;
        final horizontalPadding =
            isLargeScreen ? 24.0 : constraints.maxWidth * 0.03;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildFechaExpansion(context, filtro),
                  _buildEventoPuertaExpansion(context, filtro),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => settings.setFiltro(
                        FiltroData(fecha: DateTime.now()),
                      ),
                      icon: const Icon(Icons.filter_alt_off, size: 18),
                      label: const Text('Limpiar filtros'),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: isLargeScreen ? 800 : double.infinity,
                  ),
                  child: SolapinesList(
                    provider: scanProvider,
                    filtro: filtro,
                    limite: null,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFechaExpansion(BuildContext context, FiltroData filtro) {
    return ExpansionTile(
      key: const ValueKey('reporte_fecha'),
      tilePadding: const EdgeInsets.symmetric(horizontal: 4),
      childrenPadding: const EdgeInsets.only(bottom: 12),
      title: const Text(
        'Fecha',
        style: TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(filtro.fechaDisplayText),
      children: [
        FiltroFechaSection(
          filtro: filtro,
          onChanged: (nuevo) => context.read<SettingsProvider>().setFiltro(nuevo),
        ),
      ],
    );
  }

  Widget _buildEventoPuertaExpansion(BuildContext context, FiltroData filtro) {
    return ExpansionTile(
      key: const ValueKey('reporte_evento_puerta'),
      tilePadding: const EdgeInsets.symmetric(horizontal: 4),
      childrenPadding: const EdgeInsets.only(bottom: 12),
      title: const Text(
        'Evento y Puerta',
        style: TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(_resumenEventoPuerta(filtro)),
      children: [
        ConstrainedBox(
          // La sección es larga (6 eventos + 16 puertas): se acota y scrollea
          // sola para no comerse la lista.
          constraints: const BoxConstraints(maxHeight: 320),
          child: SingleChildScrollView(
            child: FiltroEventoPuertaSection(
              filtro: filtro,
              onChanged: (nuevo) =>
                  context.read<SettingsProvider>().setFiltro(nuevo),
            ),
          ),
        ),
      ],
    );
  }

  static String _resumenEventoPuerta(FiltroData filtro) {
    final partes = [
      ...filtro.eventos.map((e) => e.displayName),
      ...filtro.puertas.map((p) => 'Puerta $p'),
    ];
    return partes.isEmpty ? 'Todos' : partes.join(', ');
  }
}
