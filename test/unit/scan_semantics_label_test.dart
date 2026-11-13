import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/domain/entities/scan_record.dart';
import 'package:escaner_1/presentation/widgets/scan_item/scan_item_constants.dart';

void main() {
  ScanRecord record({
    List<EventoScan> eventos = const [],
    String? personaNombre,
    String? personaSolapine,
    int categoriaResidente = 0,
    String code = 'ABC123',
  }) => ScanRecord(
    id: 'id-1',
    code: code,
    type: ScanType.solapine,
    scannedAt: DateTime(2026, 10, 9, 8),
    eventos: eventos,
    status: ScanStatus.reserved,
    personaNombre: personaNombre,
    personaSolapine: personaSolapine,
    categoriaResidente: categoriaResidente,
  );

  EventoScan intento(
    Evento evento,
    DateTime timestamp, {
    ScanStatus status = ScanStatus.reserved,
  }) => EventoScan(evento: evento, timestamp: timestamp, status: status);

  group('ScanItemConstants.scanSemanticsLabel', () {
    test('arma nombre, solapín, categoría y estado', () {
      final r = record(
        personaNombre: 'Victor Cardoso',
        personaSolapine: '001',
        categoriaResidente: 1,
      );

      expect(
        ScanItemConstants.scanSemanticsLabel(
          record: r,
          statusMostrado: ScanStatus.reserved,
          referencia: null,
          eventosFiltrados: const [],
        ),
        'Victor Cardoso, solapín 001, Interno, Acceso Exitoso',
      );
    });

    test('sin credencial visible no anuncia el código escaneado', () {
      final r = record();

      expect(
        ScanItemConstants.scanSemanticsLabel(
          record: r,
          statusMostrado: ScanStatus.inactive,
          referencia: null,
          eventosFiltrados: const [],
        ),
        'Sin solapín, Usuario Inactivo',
      );
    });

    test('anuncia el solapín público, no el código de barras', () {
      final r = record(code: 'ABC001', personaSolapine: '001');

      final label = ScanItemConstants.scanSemanticsLabel(
        record: r,
        statusMostrado: ScanStatus.reserved,
        referencia: null,
        eventosFiltrados: const [],
      );

      expect(label, contains('solapín 001'));
      expect(label, isNot(contains('ABC001')));
    });

    test('un ingreso manual reservado no anuncia categoría', () {
      final r = record(personaSolapine: 'XYZ999');

      expect(
        ScanItemConstants.scanSemanticsLabel(
          record: r,
          statusMostrado: ScanStatus.reserved,
          referencia: null,
          eventosFiltrados: const [],
        ),
        'solapín XYZ999, Acceso Exitoso',
      );
    });

    test('los denegados del día van con su conteo en plural', () {
      final r = record(
        personaNombre: 'Ana',
        personaSolapine: '002',
        eventos: [
          intento(Evento.desayuno, DateTime(2026, 10, 9, 8)),
          intento(
            Evento.desayuno,
            DateTime(2026, 10, 9, 8, 5),
            status: ScanStatus.denied,
          ),
          intento(
            Evento.desayuno,
            DateTime(2026, 10, 9, 8, 9),
            status: ScanStatus.denied,
          ),
        ],
      );

      final label = ScanItemConstants.scanSemanticsLabel(
        record: r,
        statusMostrado: ScanStatus.denied,
        referencia: r.eventos.last,
        eventosFiltrados: const [],
      );

      expect(label, contains('Desayuno denegado 2 veces'));
    });

    test('un solo denegado va en singular', () {
      final r = record(
        personaNombre: 'Ana',
        eventos: [
          intento(Evento.almuerzo, DateTime(2026, 10, 9, 12)),
          intento(
            Evento.almuerzo,
            DateTime(2026, 10, 9, 12, 5),
            status: ScanStatus.denied,
          ),
        ],
      );

      final label = ScanItemConstants.scanSemanticsLabel(
        record: r,
        statusMostrado: ScanStatus.denied,
        referencia: r.eventos.last,
        eventosFiltrados: const [],
      );

      expect(label, contains('Almuerzo denegado 1 vez'));
    });

    test('una tarjeta usa "tarjeta" en la etiqueta', () {
      final r = ScanRecord(
        id: 'id-tarjeta',
        code: 'ABCDEF',
        type: ScanType.tarjeta,
        scannedAt: DateTime(2026, 10, 9, 8),
        eventos: const [],
        status: ScanStatus.reserved,
        categoriaResidente: 0,
      );

      final label = ScanItemConstants.scanSemanticsLabel(
        record: r,
        statusMostrado: ScanStatus.reserved,
        referencia: null,
        eventosFiltrados: const [],
      );

      expect(label, contains('tarjeta ABCDEF'));
    });

    test('la referencia válida agrega su evento si no está denegado', () {
      final r = record(
        personaNombre: 'Ana',
        eventos: [intento(Evento.comida, DateTime(2026, 10, 9, 13))],
      );

      final label = ScanItemConstants.scanSemanticsLabel(
        record: r,
        statusMostrado: ScanStatus.reserved,
        referencia: r.eventos.last,
        eventosFiltrados: const [],
      );

      expect(label, contains(', Comida, Escaneado, Acceso Exitoso'));
    });

    test('anuncia el canal de ingreso del intento de referencia', () {
      final r = record(
        personaNombre: 'Ana',
        eventos: [
          EventoScan(
            evento: Evento.almuerzo,
            timestamp: DateTime(2026, 10, 9, 12),
            canal: CanalIngreso.manual,
          ),
        ],
      );

      final label = ScanItemConstants.scanSemanticsLabel(
        record: r,
        statusMostrado: ScanStatus.reserved,
        referencia: r.eventos.last,
        eventosFiltrados: const [],
      );

      expect(label, contains('Torpedo'));
      expect(label, isNot(contains('Escaneado')));
    });

    test('sin referencia no anuncia origen', () {
      final r = record(personaNombre: 'Ana');

      final label = ScanItemConstants.scanSemanticsLabel(
        record: r,
        statusMostrado: ScanStatus.reserved,
        referencia: null,
        eventosFiltrados: const [],
      );

      expect(label, isNot(contains('Escaneado')));
      expect(label, isNot(contains('Torpedo')));
    });
  });

  group('ScanItemConstants.statusLabel', () {
    test('etiqueta cada estado', () {
      expect(
        ScanItemConstants.statusLabel(ScanStatus.reserved),
        'Acceso Exitoso',
      );
      expect(
        ScanItemConstants.statusLabel(ScanStatus.denied),
        'Acceso Denegado',
      );
      expect(
        ScanItemConstants.statusLabel(ScanStatus.inactive),
        'Usuario Inactivo',
      );
      expect(
        ScanItemConstants.statusLabel(ScanStatus.notReserved),
        'No reservado',
      );
    });
  });

  group('ScanItemConstants.etiquetaDenegado', () {
    test('un tipo tiene su nombre', () {
      expect(
        ScanItemConstants.etiquetaDenegado({TipoDenegado.multiple}),
        'Acceso múltiple',
      );
      expect(
        ScanItemConstants.etiquetaDenegado({TipoDenegado.cruzado}),
        'Acceso cruzado',
      );
    });

    test('ambos tipos se combinan', () {
      expect(
        ScanItemConstants.etiquetaDenegado({
          TipoDenegado.multiple,
          TipoDenegado.cruzado,
        }),
        'Acceso múltiple y cruzado',
      );
    });

    test('sin tipo queda el genérico', () {
      expect(ScanItemConstants.etiquetaDenegado(const {}), 'Acceso Denegado');
    });
  });
}
