import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:escaner_1/core/utils/edad_utils.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';
import 'package:escaner_1/presentation/widgets/scan_item/scan_avatar.dart';
import 'package:escaner_1/presentation/widgets/scan_item/scan_feed_card.dart';

void main() {
  ScanRecord record({
    String? nombre = 'Ana Pérez',
    String? solapin = 'T123',
    String? code = 'T1118643',
    int categoria = 0,
    ScanStatus status = ScanStatus.reserved,
    String? personaId,
    String? ci,
    CanalIngreso canal = CanalIngreso.escaneado,
    OrigenScan origen = OrigenScan.local,
  }) {
    // Fecha del escaneo en dd/mm/aa; la tarjeta la muestra con la hora.
    final ahora = DateTime.now();
    final fecha = DateTime(ahora.year, ahora.month, ahora.day, 12, 30);
    return ScanRecord(
      id: 'r1',
      code: code ?? 'T1118643',
      type: ScanType.solapine,
      scannedAt: fecha,
      personaId: personaId,
      personaSolapine: solapin,
      personaNombre: nombre,
      personaArea: 'Dirección de Prueba',
      personaCi: ci,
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
    // Evento y puerta viven junto a la foto; la fecha y hora van bajo el
    // evento, en la misma columna.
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

  testWidgets('el origen del intento se muestra como Torpedo o Escaneado', (
    tester,
  ) async {
    await montar(tester, record(canal: CanalIngreso.manual));
    expect(find.text('Torpedo'), findsOneWidget);
    expect(find.text('Escaneado'), findsNothing);

    // Lo importado no es un origen propio: manda el canal que trae el dato.
    await montar(tester, record(origen: OrigenScan.importado));
    expect(find.text('Escaneado'), findsOneWidget);
    expect(find.text('Importado'), findsNothing);

    await montar(
      tester,
      record(origen: OrigenScan.importado, canal: CanalIngreso.manual),
    );
    expect(find.text('Torpedo'), findsOneWidget);
    expect(find.text('Importado'), findsNothing);

    // El duplicado de un torpedo conserva su origen.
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
        solapin: 'TRCBB',
        code: 'TRCBB',
        canal: CanalIngreso.manual,
      ),
    );

    // El número escrito es el solapín: queda en el bloque de datos, no como
    // nombre.
    expect(find.text('Solapín TRCBB'), findsNothing);
    expect(find.text('TRCBB'), findsOneWidget);
    // Sin persona no se inventa una categoría.
    expect(find.text('Interno'), findsNothing);
    expect(find.text('Externo'), findsNothing);
    expect(find.text('Acceso Exitoso'), findsOneWidget);
  });

  testWidgets('el banner muestra el solapín público, no el código de barras', (
    tester,
  ) async {
    await montar(tester, record(nombre: 'Ana Pérez'));

    expect(find.text('T123'), findsOneWidget);
    // 'T1118643' es el codigoSolapin: es privado y no se muestra.
    expect(find.text('T1118643'), findsNothing);
  });

  testWidgets('sin credencial visible no muestra el código de barras', (
    tester,
  ) async {
    await montar(
      tester,
      record(nombre: 'Ana Pérez', solapin: null, code: 'T1118643'),
    );

    expect(find.text('Sin solapín'), findsOneWidget);
    expect(find.text('T1118643'), findsNothing);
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

  testWidgets('la foto crece hasta el tope en una pantalla ancha', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await montar(tester, record());

    final foto = tester.getRect(find.byType(ScanAvatar));

    // La foto ya no se queda en el tope viejo de 176dp: toma el ancho que le
    // dejan los datos.
    expect(foto.width, greaterThanOrEqualTo(190));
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

  testWidgets('el evento va bajo la foto y al mismo nivel que la puerta', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await montar(tester, record());

    final foto = tester.getRect(find.byType(ScanAvatar));
    final evento = tester.getRect(find.byKey(const ValueKey('scan_feed_evento')));
    final puerta = tester.getRect(find.byKey(const ValueKey('scan_feed_puerta')));

    // El evento es de la columna de la foto: no se Sale hacia la columna de
    // los datos.
    expect(evento.left, lessThan(foto.right));
    expect(evento.right, lessThanOrEqualTo(foto.right + 1));
    // El evento y la puerta quedan en la misma línea horizontal.
    expect(evento.center.dy, closeTo(puerta.center.dy, 2));
  });

  testWidgets('la fecha y hora va bajo el evento, en la columna de la foto', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await montar(tester, record());

    final foto = tester.getRect(find.byType(ScanAvatar));
    final evento = tester.getRect(find.byKey(const ValueKey('scan_feed_evento')));
    final fecha = tester.getRect(find.byKey(const ValueKey('scan_feed_fecha')));

    // La fecha va DEBAJO del evento.
    expect(fecha.top, greaterThanOrEqualTo(evento.bottom - 1));
    // Y se queda en la columna de la foto: no invade la de los datos.
    expect(fecha.left, lessThan(foto.right));
    expect(fecha.right, lessThanOrEqualTo(foto.right + 1));
    // La fecha y hora es una sola en la card: la del pie se fue.
    expect(find.textContaining('12:30'), findsOneWidget);
  });

  testWidgets('los datos de la columna derecha van con la misma separación', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await montar(tester, record(ci: '010426789'));

    final solapin = tester.getRect(find.text('T123'));
    final badge = tester.getRect(find.byKey(const ValueKey('scan_feed_tipo')));
    final edad = tester.getRect(find.byKey(const ValueKey('scan_feed_edad')));
    final puerta = tester.getRect(find.byKey(const ValueKey('scan_feed_puerta')));

    // La separación entre los datos es siempre la misma, y nunca menor que
    // el mínimo con el que se armaron.
    final gap1 = badge.top - solapin.bottom;
    final gap2 = edad.top - badge.bottom;
    expect(gap1, closeTo(gap2, 1));
    expect(gap1, greaterThanOrEqualTo(14));
    // El alto que sobra en la columna se queda entre la edad y la puerta: la
    // puerta queda al pie de la columna, nunca pegada a la edad.
    expect(puerta.top - edad.bottom, greaterThanOrEqualTo(14));
  });

  testWidgets('la edad se dibuja como un dato más, sin icono ni caja', (
    tester,
  ) async {
    const ci = '010426789';
    await montar(tester, record(ci: ci));

    final edad = EdadUtils.edadDesdeCi(ci);
    expect(edad, isNotNull);

    // Mismo tamaño y peso que el resto de los datos de la columna.
    final texto = tester.widget<Text>(find.text('$edad años'));
    expect(texto.style?.fontSize, 16);
    expect(texto.style?.fontWeight, FontWeight.w600);

    // Sin icono: la edad es texto, como el solapín.
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('scan_feed_edad')),
        matching: find.byType(Icon),
      ),
      findsNothing,
    );

    // Y sin panel: la fila de la edad no tiene fondo, ni borde, ni caja.
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('scan_feed_edad')),
        matching: find.byType(Container),
      ),
      findsNothing,
    );
  });

  testWidgets('el bloque de contexto no queda pegado al borde inferior', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await montar(tester, record());

    final cuerpo = tester.getRect(
      find.byKey(const ValueKey('scan_feed_cuerpo')),
    );
    final fecha = tester.getRect(find.byKey(const ValueKey('scan_feed_fecha')));
    final puerta = tester.getRect(
      find.byKey(const ValueKey('scan_feed_puerta')),
    );

    // El evento con su fecha y la puerta se levantan del borde inferior: hay
    // holgura abajo y no quedan pegados al pie de la card.
    expect(cuerpo.bottom - fecha.bottom, greaterThanOrEqualTo(24));
    expect(cuerpo.bottom - puerta.bottom, greaterThanOrEqualTo(24));
  });

  testWidgets('la edad sale del CI de la persona', (tester) async {
    const ci = '010426789';
    await montar(tester, record(ci: ci));

    final edad = EdadUtils.edadDesdeCi(ci);
    expect(edad, isNotNull);
    expect(find.text('$edad años'), findsOneWidget);
  });

  testWidgets('sin CI o con un CI ilegible no se muestra la edad', (
    tester,
  ) async {
    await montar(tester, record());
    expect(find.textContaining('años'), findsNothing);

    await montar(tester, record(ci: 'no-es-un-ci'));
    expect(find.textContaining('años'), findsNothing);
  });

  group('tarjeta de alimentación', () {
    ScanRecord recordTarjeta({
      int? categoria,
      String? ci,
      bool sinFecha = false,
      String? estado,
      String? tipo,
    }) {
      final ahora = DateTime.now();
      final fecha = DateTime(ahora.year, ahora.month, ahora.day, 12, 30);
      return ScanRecord(
        id: 't1',
        code: 'TAE0DDBJX20',
        type: ScanType.tarjeta,
        scannedAt: fecha,
        personaId: '0fa9dce430598b4a2d26fb6e9ce1320a',
        personaSolapine: 'TAE0DDBJX20',
        personaNombre: 'Meliza Diaz Blanco',
        personaCi: ci,
        categoriaResidente: categoria,
        tarjetaId: '1632',
        tarjetaEstado: estado ?? 'Con Acceso',
        tarjetaTipo: tipo ?? 'Nuevo Ingreso',
        tarjetaVence: sinFecha ? null : DateTime(2026, 10, 25),
        eventos: [
          EventoScan(
            evento: Evento.almuerzo,
            timestamp: fecha,
            puerta: '111',
            status: ScanStatus.reserved,
          ),
        ],
        status: ScanStatus.reserved,
      );
    }

    testWidgets('muestra nombre, estado, tipo y vencimiento', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await montar(tester, recordTarjeta());

      expect(find.text('Meliza Diaz Blanco'), findsOneWidget);
      // El número de la tarjeta es su credencial visible.
      expect(find.text('TAE0DDBJX20'), findsOneWidget);
      expect(find.text('Con Acceso'), findsOneWidget);
      expect(find.text('Nuevo Ingreso'), findsOneWidget);
      expect(find.text('Vence 25/10/2026'), findsOneWidget);
      expect(find.byKey(const ValueKey('scan_feed_tarjeta')), findsOneWidget);
    });

    testWidgets('sin la persona en el catálogo no inventa Interno/Externo', (
      tester,
    ) async {
      await montar(tester, recordTarjeta());

      expect(find.text('Externo'), findsNothing);
      expect(find.text('Interno'), findsNothing);
    });

    testWidgets('con la persona en el catálogo muestra categoría y edad', (
      tester,
    ) async {
      const ci = '010426789';
      await montar(tester, recordTarjeta(categoria: 1, ci: ci));

      final edad = EdadUtils.edadDesdeCi(ci);
      expect(edad, isNotNull);
      expect(find.text('Interno'), findsOneWidget);
      expect(find.textContaining('$edad años'), findsOneWidget);
    });

    testWidgets('sin fecha de configuración dice "Sin Fecha"', (tester) async {
      await montar(tester, recordTarjeta(sinFecha: true));

      expect(find.text('Vence Sin Fecha'), findsOneWidget);
    });
  });
}
