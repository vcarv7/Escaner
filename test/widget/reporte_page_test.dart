import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:escaner_1/presentation/pages/reporte_page.dart';
import 'package:escaner_1/presentation/providers/scan_provider.dart';
import 'package:escaner_1/presentation/providers/settings_provider.dart';

void main() {
  late ScanProvider scanProvider;
  late SettingsProvider settingsProvider;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    scanProvider = ScanProvider();
    settingsProvider = SettingsProvider();
  });

  tearDown(() {
    scanProvider.dispose();
    settingsProvider.dispose();
  });

  Future<void> montar(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ScanProvider>.value(value: scanProvider),
          ChangeNotifierProvider<SettingsProvider>.value(
            value: settingsProvider,
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: ReportePage())),
      ),
    );
    await tester.pump();
  }

  testWidgets('el body muestra solo la lista de resultados', (tester) async {
    await montar(tester);

    expect(find.text('Sin resultados'), findsOneWidget);
    // Las secciones de filtro ya no viven en el body (están en el AppBar).
    expect(find.text('Fecha'), findsNothing);
    expect(find.text('Evento y Puerta'), findsNothing);
  });

  testWidgets('la cabecera ofrece importar y exportar sin FABs', (
    tester,
  ) async {
    await montar(tester);

    expect(find.byKey(const ValueKey('reporte_importar')), findsOneWidget);
    expect(find.byKey(const ValueKey('reporte_exportar')), findsOneWidget);
    expect(find.text('Importar'), findsOneWidget);
    expect(find.text('Exportar'), findsOneWidget);

    // Con la lista vacía no hay resumen, pero las acciones siguen disponibles.
    expect(
      find.byKey(const ValueKey('reporte_resumen_solapines')),
      findsNothing,
    );
    expect(find.byType(FloatingActionButton), findsNothing);
  });
}
