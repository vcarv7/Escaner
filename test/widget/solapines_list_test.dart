import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/persona.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';
import 'package:escaner_1/presentation/providers/persona_provider.dart';
import 'package:escaner_1/presentation/providers/plan_provider.dart';
import 'package:escaner_1/presentation/providers/scan_provider.dart';
import 'package:escaner_1/presentation/providers/settings_provider.dart';
import 'package:escaner_1/presentation/widgets/scan_item/scan_record_card.dart';
import 'package:escaner_1/presentation/widgets/solapines_list.dart';

import '../provider/persona_provider_test.mocks.dart';

void main() {
  late PersonaProvider personaProvider;
  late ScanProvider scanProvider;
  late PlanProvider planProvider;

  setUp(() async {
    final mockRepository = MockPersonaRepository();
    final mockCacheService = MockPersonaCacheService();
    personaProvider = PersonaProvider(
      repository: mockRepository,
      cacheService: mockCacheService,
    );
    when(mockRepository.getAllPersonas()).thenAnswer(
      (_) async => const [
        Persona(
          idPersona: '1',
          codigoSolapin: 'ABC001',
          solapin: '001',
          nombreCompleto: 'Uno',
        ),
        Persona(
          idPersona: '2',
          codigoSolapin: 'ABC002',
          solapin: '002',
          nombreCompleto: 'Dos',
        ),
        Persona(
          idPersona: '3',
          codigoSolapin: 'ABC003',
          solapin: '003',
          nombreCompleto: 'Tres',
        ),
        Persona(
          idPersona: '4',
          codigoSolapin: 'ABC004',
          solapin: '004',
          nombreCompleto: 'Cuatro',
        ),
        Persona(
          idPersona: '5',
          codigoSolapin: 'ABC005',
          solapin: '005',
          nombreCompleto: 'Cinco',
        ),
        Persona(
          idPersona: '6',
          codigoSolapin: 'ABC006',
          solapin: '006',
          nombreCompleto: 'Seis',
        ),
      ],
    );
    when(mockRepository.hasCache()).thenAnswer((_) async => true);
    when(mockCacheService.loadMeta()).thenAnswer((_) async => null);
    await personaProvider.loadFromCache();

    scanProvider = ScanProvider();
    planProvider = PlanProvider();
    for (var i = 1; i <= 4; i++) {
      scanProvider.processScan(
        'ABC00$i',
        Evento.desayuno,
        '111',
        personaProvider,
      );
    }
  });

  tearDown(() {
    personaProvider.dispose();
    scanProvider.dispose();
    planProvider.dispose();
  });

  Future<void> montar(
    WidgetTester tester, {
    FiltroData? filtro,
    int? limite,
    Evento? eventoActual,
  }) async {
    await tester.binding.setSurfaceSize(const Size(800, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ChangeNotifierProvider<PlanProvider>.value(
        value: planProvider,
        child: MaterialApp(
          home: Scaffold(
            body: SolapinesList(
              provider: scanProvider,
              filtro: filtro,
              limite: limite,
              eventoActual: eventoActual,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('el feed del escáner muestra como máximo el límite', (
    tester,
  ) async {
    await montar(tester, filtro: null, limite: 3);

    expect(find.byType(ScanRecordCard), findsNWidgets(3));
  });

  testWidgets('el feed del escáner cambia el contador por la franja del plan', (
    tester,
  ) async {
    await montar(
      tester,
      filtro: null,
      limite: 3,
      eventoActual: Evento.desayuno,
    );
    expect(find.byKey(const ValueKey('plan_crear')), findsOneWidget);
    // El contador viejo ya no existe en el feed.
    expect(find.text('4 Solapines'), findsNothing);

    // Sin evento seleccionado la franja no aparece.
    await montar(tester, filtro: null, limite: 3);
    expect(find.byKey(const ValueKey('plan_crear')), findsNothing);
  });

  testWidgets('el feed solo muestra los escaneos de HOY', (tester) async {
    final ayer = DateTime.now().subtract(const Duration(days: 1));
    scanProvider.processScan(
      'ABC005',
      Evento.desayuno,
      '111',
      personaProvider,
      timestamp: ayer,
    );

    await montar(tester, filtro: null, limite: 3);
    expect(find.byType(ScanRecordCard), findsNWidgets(3));
    // El escaneo de ayer no entra al feed…
    expect(find.text('Cinco'), findsNothing);

    // …pero sigue disponible en Reporte con el filtro de ese día.
    await montar(tester, filtro: FiltroData(fecha: ayer), limite: null);
    expect(find.text('Cinco'), findsOneWidget);
  });

  testWidgets('el feed se filtra por el evento seleccionado', (tester) async {
    // Los 4 sembrados son desayuno de HOY.
    await montar(
      tester,
      filtro: null,
      limite: 3,
      eventoActual: Evento.desayuno,
    );
    expect(find.byType(ScanRecordCard), findsNWidgets(3));

    // Cambiar de evento arranca vacío hasta que se escanee de ese evento.
    await montar(
      tester,
      filtro: null,
      limite: 3,
      eventoActual: Evento.desayunoDoble,
    );
    expect(find.byType(ScanRecordCard), findsNothing);
    expect(find.text('Sin resultados'), findsOneWidget);

    scanProvider.processScan('ABC005', Evento.almuerzo, '111', personaProvider);
    await montar(
      tester,
      filtro: null,
      limite: 3,
      eventoActual: Evento.almuerzo,
    );
    expect(find.byType(ScanRecordCard), findsOneWidget);
    expect(find.text('Cinco'), findsOneWidget);
  });

  testWidgets('en Reporte (limite null) se ven todos los resultados', (
    tester,
  ) async {
    await montar(
      tester,
      filtro: FiltroData(fecha: DateTime.now()),
      limite: null,
    );

    expect(find.byType(ScanRecordCard), findsNWidgets(4));
    // El resumen de Reporte refleja el conjunto filtrado.
    final resumenSolapines = find.byKey(
      const ValueKey('reporte_resumen_solapines'),
    );
    expect(resumenSolapines, findsOneWidget);
    expect(
      find.descendant(of: resumenSolapines, matching: find.text('4')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: resumenSolapines, matching: find.text('Solapines')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('reporte_resumen_tarjetas')),
      findsOneWidget,
    );
  });

  testWidgets('Reporte muestra un acceso por día de la misma persona', (
    tester,
  ) async {
    final hoy = DateTime.now();
    final ayer = DateTime(hoy.year, hoy.month, hoy.day)
        .subtract(const Duration(days: 1));
    // Uno de los cuatro sembrados ya había pasado el día anterior: son dos
    // accesos distintos y el PDF los lista en dos hojas (issue #76).
    scanProvider.processScan(
      'ABC001',
      Evento.desayuno,
      '111',
      personaProvider,
      timestamp: ayer.add(const Duration(hours: 7)),
    );

    await montar(
      tester,
      filtro: FiltroData(
        fecha: hoy,
        tipoRango: TipoRangoFecha.personalizado,
        fechaInicio: ayer,
        fechaFin: DateTime(hoy.year, hoy.month, hoy.day, 23, 59, 59),
      ),
      limite: null,
    );

    expect(find.byType(ScanRecordCard), findsNWidgets(5));
    // La misma persona aparece una vez por día.
    expect(find.text('Uno'), findsNWidgets(2));

    final resumenSolapines = find.byKey(
      const ValueKey('reporte_resumen_solapines'),
    );
    expect(
      find.descendant(of: resumenSolapines, matching: find.text('5')),
      findsOneWidget,
    );
  });

  testWidgets('Reporte separa los eventos del mismo día en accesos', (
    tester,
  ) async {
    final hoy = DateTime.now();
    // Dos ya comió hoy: desayuno (sembrado) y almuerzo.
    scanProvider.processScan(
      'ABC002',
      Evento.almuerzo,
      '111',
      personaProvider,
    );

    await montar(
      tester,
      filtro: FiltroData(fecha: hoy),
      limite: null,
    );

    expect(find.byType(ScanRecordCard), findsNWidgets(5));
    expect(find.text('Dos'), findsNWidgets(2));
  });

  testWidgets('sin coincidencias muestra el EmptyState', (tester) async {
    await montar(
      tester,
      filtro: FiltroData(fecha: DateTime(2026, 1, 1)),
      limite: null,
    );

    expect(find.text('Sin resultados'), findsOneWidget);
    expect(find.byType(ScanRecordCard), findsNothing);
  });

  group('filtro y contador de origen', () {
    testWidgets('el filtro por origen deja su chip para quitarlo', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();

      await montar(
        tester,
        filtro: FiltroData(
          fecha: DateTime.now(),
          canales: [CanalIngreso.manual],
        ),
        limite: null,
      );

      expect(
        find.bySemanticsLabel('Quitar filtro de origen: Torpedo'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('el contador solo suma torpedos válidos', (tester) async {
      // Cinco entró a mano: suma. Seis se escaneó y el FAB lo repitió: el
      // segundo intento quedó denegado y no suma.
      scanProvider.processScan(
        'ABC005',
        Evento.desayuno,
        '111',
        personaProvider,
        permitirDesconocido: true,
        manual: true,
      );
      scanProvider.processScan(
        'ABC006',
        Evento.desayuno,
        '111',
        personaProvider,
      );
      scanProvider.processScan(
        'ABC006',
        Evento.desayuno,
        '111',
        personaProvider,
        permitirDesconocido: true,
        manual: true,
      );

      await montar(
        tester,
        filtro: FiltroData(
          fecha: DateTime.now(),
          canales: [CanalIngreso.manual],
        ),
        limite: null,
      );

      // La lista sí muestra los dos registros con algún intento manual…
      expect(find.byType(ScanRecordCard), findsNWidgets(2));
      // …pero el contador cuenta solo el que cogió comida.
      final metrica = find.byKey(const ValueKey('reporte_resumen_torpedos'));
      expect(metrica, findsOneWidget);
      expect(
        find.descendant(of: metrica, matching: find.text('1')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: metrica, matching: find.text('Torpedo')),
        findsOneWidget,
      );
    });

    testWidgets('sin filtro de origen no aparece el contador de torpedos', (
      tester,
    ) async {
      await montar(
        tester,
        filtro: FiltroData(fecha: DateTime.now()),
        limite: null,
      );

      expect(
        find.byKey(const ValueKey('reporte_resumen_torpedos')),
        findsNothing,
      );
    });
  });
}
