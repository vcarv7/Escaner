import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/theme/scanner_theme.dart';
import '../providers/scan_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/solapines_list.dart';

/// Página Reporte: la lista completa de resultados del filtro activo, con
/// todo el cuerpo disponible. Los selectores de filtro (fecha; evento;
/// puerta) viven en el AppBar y los arma `HomePage`.
class ReportePage extends StatelessWidget {
  const ReportePage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final scanProvider = context.watch<ScanProvider>();

    return ColoredBox(
      color: ScannerTheme.background,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isLargeScreen = constraints.maxWidth > 600;

          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: isLargeScreen ? 800 : double.infinity,
              ),
              child: SolapinesList(
                provider: scanProvider,
                filtro: settings.filtro,
                limite: null,
              ),
            ),
          );
        },
      ),
    );
  }
}
