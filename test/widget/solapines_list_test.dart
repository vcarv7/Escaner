import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/persona.dart';
import 'package:escaner_1/presentation/providers/persona_provider.dart';
import 'package:escaner_1/presentation/providers/scan_provider.dart';
import 'package:escaner_1/presentation/providers/settings_provider.dart';
import 'package:escaner_1/presentation/widgets/scan_item/scan_record_card.dart';
import 'package:escaner_1/presentation/widgets/solapines_list.dart';

import '../provider/persona_provider_test.mocks.dart';

void main() {
  late PersonaProvider personaProvider;
  late ScanProvider scanProvider;

  setUp(() async {
    final mockRepository = MockPersonaRepository();
    final mockCacheService = MockPersonaCacheService();
    personaProvider = PersonaProvider(
      repository: mockRepository,
      cacheService: mockCacheService,
    );
    when(mockRepository.getAllPersonas()).thenAnswer((_) async => const [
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
        ]);
    when(mockRepository.hasCache()).thenAnswer((_) async => true);
    when(mockCacheService.loadMeta()).thenAnswer((_) async => null);
    await personaProvider.loadFromCache();

    scanProvider = ScanProvider();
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
  });

  Future<void> montar(WidgetTester tester, {FiltroData? filtro, int? limite}) async {
    await tester.binding.setSurfaceSize(const Size(800, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SolapinesList(
            provider: scanProvider,
            filtro: filtro,
            limite: limite,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('el feed del escáner muestra como máximo el límite',
      (tester) async {
    await montar(tester, filtro: null, limite: 3);

    expect(find.byType(ScanRecordCard), findsNWidgets(3));
  });

  testWidgets('en Reporte (limite null) se ven todos los resultados',
      (tester) async {
    await montar(
      tester,
      filtro: FiltroData(fecha: DateTime.now()),
      limite: null,
    );

    expect(find.byType(ScanRecordCard), findsNWidgets(4));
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
}
