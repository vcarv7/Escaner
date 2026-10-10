import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:escaner_1/domain/entities/evento.dart';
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
    await tester.binding.setSurfaceSize(const Size(800, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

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

  testWidgets('muestra las dos secciones de filtro y limpiar', (tester) async {
    await montar(tester);

    expect(find.text('Fecha'), findsOneWidget);
    expect(find.text('Evento y Puerta'), findsOneWidget);
    expect(find.text('Limpiar filtros'), findsOneWidget);
  });

  testWidgets('toggle de un evento actualiza el filtro', (tester) async {
    await montar(tester);

    await tester.tap(find.text('Evento y Puerta'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Desayuno'));
    await tester.pumpAndSettle();

    expect(settingsProvider.filtro.eventos, contains(Evento.desayuno));
  });

  testWidgets('limpiar filtros resetea eventos y puertas', (tester) async {
    settingsProvider.setFiltro(
      FiltroData(
        fecha: DateTime.now(),
        eventos: const [Evento.desayuno],
        puertas: const ['111'],
      ),
    );
    await montar(tester);

    await tester.tap(find.text('Limpiar filtros'));
    await tester.pumpAndSettle();

    expect(settingsProvider.filtro.eventos, isEmpty);
    expect(settingsProvider.filtro.puertas, isEmpty);
  });
}
