import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';
import 'package:escaner_1/presentation/widgets/scan_item/scan_avatar.dart';
import 'package:escaner_1/presentation/widgets/scan_item/scan_feed_card.dart';

void main() {
  ScanRecord record({
    String? nombre = 'Ana Pérez',
    String? solapin = 'T123',
    String? code = 'T123',
    int categoria = 0,
    ScanStatus status = ScanStatus.reserved,
    String? personaId,
    CanalIngreso canal = CanalIngreso.escaneado,
    OrigenScan origen = OrigenScan.local,
  }) {
    // Fecha del escaneo en dd/mm/aa; la tarjeta la muestra con la hora.
    final ahora = DateTime.now();
    final fecha = DateTime(ahora.year, ahora.month, ahora.day, 12, 30);
    return ScanRecord(
      id: 'r1',
      code: code ?? 'T123',
      type: ScanType.solapine,
      scannedAt: fecha,
      personaId: personaId,
      personaSolapine: solapin,
      personaNombre: nombre,
      personaArea: 'Dirección de Prueba',
      categoriaResidente: categoria,
      eventos: [
        EventoScan(
          evento: Evento.almuerzo,
          timestamp: fecha,
          puerta: '111',
          status: status,
          canal: canal,
          origen: origen,
        ),
      ],
      status: status,
    );
  }

  Future<void> montar(WidgetTester tester, ScanRecord r) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ScanFeedCard(record: r, evento: Evento.almuerzo, puerta: '111'),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('tarjeta reservada: identidad, estado y fecha', (
    tester,
  ) async {
    await montar(tester, record());

    expect(find.text('Ana Pérez'), findsOneWidget);
    final nombre = tester.widget<Text>(find.text('Ana Pérez'));
    expect(nombre.maxLines, 1);
    expect(find.text('T123'), findsOneWidget);
    expect(find.text('Externo'), findsOneWidget);
    expect(find.text('Reservado'), findsNothing);
    expect(find.text('Acceso Exitoso'), findsOneWidget);
    // El origen del intento vive al pie, junto al estado.
    expect(find.text('Escaneado'), findsOneWidget);
    // El área salió de la tarjeta y los labels de sección ya no existen.
    expect(find.text('SOLAPÍN'), findsNothing);
    expect(find.text('ÁREA'), findsNothing);
    expect(find.byKey(const ValueKey('scan_area')), findsNothing);
    // Evento y puerta viven ahora junto a la foto; la fecha y hora quedan en
    // su propia fila del pie.
    expect(find.text('Almuerzo'), findsOneWidget);
    expect(find.text('Puerta 111'), findsOneWidget);
    expect(find.textContaining('12:30'), findsOneWidget);
  });

  testWidgets('tarjeta denegada muestra el estado en rojo', (tester) async {
    await montar(tester, record(status: ScanStatus.denied));

    // Repetir el evento del día es un duplicado, no un "denegado" genérico.
    expect(find.text('Duplicado'), findsOneWidget);
    expect(find.text('Denegado'), findsNothing);
    expect(find.text('Acceso Denegado x1'), findsOneWidget);
  });

  testWidgets('un ingreso por el FAB se muestra como Torpedo', (tester) async {
    await montar(tester, record(canal: CanalIngreso.manual));

    expect(find.text('Torpedo'), findsOneWidget);
    expect(find.text('Escaneado'), findsNothing);
  });

  testWidgets('un intento importado conserva su canal de ingreso', (
    tester,
  ) async {
    await montar(tester, record(origen: OrigenScan.importado));

    // Lo importado no es un origen propio: manda el canal que trae el dato.
    expect(find.text('Escaneado'), findsOneWidget);
    expect(find.text('Importado'), findsNothing);
  });

  testWidgets('un torpedo importado se muestra como Torpedo', (tester) async {
    await montar(
      tester,
      record(origen: OrigenScan.importado, canal: CanalIngreso.manual),
    );

    expect(find.text('Torpedo'), findsOneWidget);
    expect(find.text('Importado'), findsNothing);
  });

  testWidgets('el duplicado de un torpedo conserva su origen', (tester) async {
    await montar(
      tester,
      record(status: ScanStatus.denied, canal: CanalIngreso.manual),
    );

    expect(find.text('Torpedo'), findsOneWidget);
    expect(find.text('Duplicado'), findsOneWidget);
  });

  testWidgets('un denegado repetido agrupa motivo y cantidad', (tester) async {
    final base = record(status: ScanStatus.denied);
    final intento = base.eventos.first;
    final repetido = base.copyWith(
      eventos: [
        intento,
        EventoScan(
          evento: Evento.almuerzo,
          timestamp: intento.timestamp.add(const Duration(minutes: 1)),
          puerta: '111',
          status: ScanStatus.denied,
        ),
      ],
    );

    await montar(tester, repetido);

    expect(find.text('Acceso múltiple x2'), findsOneWidget);
  });

  testWidgets('ingreso manual sin persona no muestra nombre ni categoría', (
    tester,
  ) async {
    await montar(
      tester,
      record(
        nombre: null,
        solapin: null,
        code: 'TRCBB',
        canal: CanalIngreso.manual,
      ),
    );

    // El código queda solo en el bloque de datos, no como nombre.
    expect(find.text('Solapín TRCBB'), findsNothing);
    expect(find.text('TRCBB'), findsOneWidget);
    // Sin persona no se inventa una categoría.
    expect(find.text('Interno'), findsNothing);
    expect(find.text('Externo'), findsNothing);
    expect(find.text('Acceso Exitoso'), findsOneWidget);
  });

  testWidgets('la foto va a la izquierda y los datos siempre a su derecha', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await montar(tester, record(nombre: 'Alejandro Rodríguez Martínez'));

    final foto = tester.getRect(find.byType(ScanAvatar));
    final solapin = tester.getRect(find.text('T123'));
    final badge = tester.getRect(find.text('Externo'));

    // Foto pegada al borde izquierdo de la tarjeta y con todo el tamaño que el
    // ancho permite (nunca apilada debajo del nombre ni encima de los datos).
    expect(foto.left, lessThan(24));
    expect(foto.width, greaterThanOrEqualTo(120));
    // Los datos arrancan a la derecha de la foto, no debajo.
    expect(solapin.left, greaterThan(foto.right));
    expect(badge.left, greaterThan(foto.right));
  });

  testWidgets('entra en pantalla angosta con la escala de la app', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.18)),
          child: child!,
        ),
        home: Scaffold(
          body: ScanFeedCard(
            record: record(nombre: 'Alejandro Rodríguez Martínez'),
            evento: Evento.almuerzo,
            puerta: '111',
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Alejandro Rodríguez Martínez'), findsOneWidget);
  });

  testWidgets('evento y puerta van debajo del badge y hasta el borde de la card', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await montar(tester, record());

    final foto = tester.getRect(find.byType(ScanAvatar));
    final badge = tester.getRect(find.text('Externo'));
    final evento = tester.getRect(find.text('Almuerzo'));
    final puerta = tester.getRect(find.text('Puerta 111'));
    final card = tester.getRect(find.byType(ScanFeedCard));

    // El orden es solapín -> badge -> evento -> puerta, uno debajo de otro.
    expect(badge.top, greaterThan(foto.top));
    expect(evento.top, greaterThanOrEqualTo(badge.bottom));
    expect(puerta.top, greaterThanOrEqualTo(evento.bottom));
    // Todo el bloque queda a la derecha de la foto...
    expect(evento.left, greaterThan(foto.right));
    expect(puerta.left, greaterThan(foto.right));
    // ...y llega hasta el margen interno de la tarjeta (16 dp).
    expect(evento.right, closeTo(card.right - 16, 1));
    expect(puerta.right, closeTo(card.right - 16, 1));
  });
}
