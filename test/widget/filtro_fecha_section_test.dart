import 'package:material_ui/material_ui.dart';
// `GlobalMaterialLocalizations` sale de material_ui; de Flutter solo el
// delegate de widgets, y el de Cupertino del paquete aparte.
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/presentation/providers/settings_provider.dart';
import 'package:escaner_1/presentation/widgets/filtros/filtro_fecha_section.dart';

void main() {
  Future<void> montar(
    WidgetTester tester,
    FiltroData inicial,
    void Function(FiltroData) capturar,
  ) async {
    var actual = inicial;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('es')],
        locale: const Locale('es'),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => FiltroFechaSection(
              filtro: actual,
              onChanged: (nuevo) {
                actual = nuevo;
                capturar(nuevo);
                setState(() {});
              },
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('cambiar a Predefinido emite el filtro con ese tipo', (
    tester,
  ) async {
    FiltroData? emitido;
    await montar(
      tester,
      FiltroData(fecha: DateTime(2026, 10, 9)),
      (f) => emitido = f,
    );

    await tester.tap(find.text('Predefinido'));
    await tester.pump();

    expect(emitido?.tipoRango, TipoRangoFecha.predefinido);
  });

  testWidgets('predefinido: elegir Ayer emite ese rango', (tester) async {
    FiltroData? emitido;
    await montar(
      tester,
      FiltroData(
        fecha: DateTime(2026, 10, 9),
        tipoRango: TipoRangoFecha.predefinido,
      ),
      (f) => emitido = f,
    );

    await tester.tap(find.text('Hoy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ayer').last);
    await tester.pumpAndSettle();

    expect(emitido?.predefinido, RangoPredefinido.ayer);
  });

  testWidgets('rango abre en el mes del inicio', (tester) async {
    await montar(
      tester,
      FiltroData(
        fecha: DateTime(2026, 11, 9),
        tipoRango: TipoRangoFecha.personalizado,
        fechaInicio: DateTime(2026, 10, 5),
      ),
      (_) {},
    );

    expect(find.text('octubre de 2026'), findsOneWidget);
    expect(find.text('Ahora tocá el día de fin.'), findsOneWidget);
  });

  testWidgets('rango: dos toques arman el rango', (tester) async {
    FiltroData? emitido;
    await montar(
      tester,
      FiltroData(
        fecha: DateTime(2026, 10, 9),
        tipoRango: TipoRangoFecha.personalizado,
      ),
      (f) => emitido = f,
    );

    await tester.tap(find.text('5'));
    await tester.pump();

    expect(emitido?.fechaInicio, DateTime(2026, 10, 5));
    expect(emitido?.fechaFin, isNull);
    expect(find.text('Ahora tocá el día de fin.'), findsOneWidget);

    await tester.tap(find.text('9'));
    await tester.pump();

    expect(emitido?.fechaInicio, DateTime(2026, 10, 5));
    expect(emitido?.fechaFin, DateTime(2026, 10, 9));
    expect(find.text('Del 5/10/2026 al 9/10/2026'), findsOneWidget);
  });

  testWidgets('rango: un fin anterior se normaliza', (tester) async {
    FiltroData? emitido;
    await montar(
      tester,
      FiltroData(
        fecha: DateTime(2026, 10, 9),
        tipoRango: TipoRangoFecha.personalizado,
      ),
      (f) => emitido = f,
    );

    await tester.tap(find.text('9'));
    await tester.pump();
    await tester.tap(find.text('5'));
    await tester.pump();

    expect(emitido?.fechaInicio, DateTime(2026, 10, 5));
    expect(emitido?.fechaFin, DateTime(2026, 10, 9));
  });

  testWidgets('rango: el tercer toque reinicia el rango', (tester) async {
    FiltroData? emitido;
    await montar(
      tester,
      FiltroData(
        fecha: DateTime(2026, 10, 9),
        tipoRango: TipoRangoFecha.personalizado,
      ),
      (f) => emitido = f,
    );

    await tester.tap(find.text('5'));
    await tester.pump();
    await tester.tap(find.text('9'));
    await tester.pump();
    await tester.tap(find.text('12'));
    await tester.pump();

    expect(emitido?.fechaInicio, DateTime(2026, 10, 12));
    expect(emitido?.fechaFin, isNull);
    expect(find.text('Ahora tocá el día de fin.'), findsOneWidget);
  });

  testWidgets('única: un toque elige la fecha', (tester) async {
    FiltroData? emitido;
    await montar(
      tester,
      FiltroData(fecha: DateTime(2026, 10, 9)),
      (f) => emitido = f,
    );

    await tester.tap(find.text('12'));
    await tester.pump();

    expect(emitido?.fecha, DateTime(2026, 10, 12));
    expect(find.text('Fecha seleccionada: 12/10/2026'), findsOneWidget);
  });

  testWidgets('el calendario y sus ayudas están en español', (tester) async {
    await montar(tester, FiltroData(fecha: DateTime(2026, 10, 9)), (_) {});

    expect(find.text('octubre de 2026'), findsOneWidget);
    // L = lunes en el encabezado de días; en inglés no existe.
    expect(find.text('L'), findsOneWidget);
    expect(find.byTooltip('Mes siguiente'), findsOneWidget);
    expect(find.byTooltip('Mes anterior'), findsOneWidget);
  });

  testWidgets('navega al mes siguiente', (tester) async {
    await montar(tester, FiltroData(fecha: DateTime(2026, 10, 9)), (_) {});

    await tester.tap(find.byTooltip('Mes siguiente'));
    await tester.pump();

    expect(find.text('noviembre de 2026'), findsOneWidget);
  });
}
