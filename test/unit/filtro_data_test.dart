import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/domain/entities/evento.dart';
import 'package:escaner_1/presentation/providers/settings_provider.dart';

void main() {
  group('FiltroData.fechaEnRango', () {
    test('única acepta solo el día elegido', () {
      final filtro = FiltroData(fecha: DateTime(2026, 10, 9, 15, 0));
      expect(filtro.fechaEnRango(DateTime(2026, 10, 9, 8, 0)), isTrue);
      expect(filtro.fechaEnRango(DateTime(2026, 10, 8, 23, 59)), isFalse);
      expect(filtro.fechaEnRango(DateTime(2026, 10, 10, 0, 1)), isFalse);
    });

    test('predefinido hoy acepta solo hoy', () {
      final now = DateTime.now();
      final filtro = FiltroData(
        fecha: now,
        tipoRango: TipoRangoFecha.predefinido,
        predefinido: RangoPredefinido.hoy,
      );
      expect(filtro.fechaEnRango(now), isTrue);
      expect(
        filtro.fechaEnRango(now.subtract(const Duration(days: 1))),
        isFalse,
      );
    });

    test('rango con solo inicio queda abierto hacia adelante', () {
      final filtro = FiltroData(
        fecha: DateTime(2026, 10, 1),
        tipoRango: TipoRangoFecha.personalizado,
        fechaInicio: DateTime(2026, 10, 9),
      );
      expect(filtro.fechaEnRango(DateTime(2026, 10, 9)), isTrue);
      expect(filtro.fechaEnRango(DateTime(2026, 11, 1)), isTrue);
      expect(filtro.fechaEnRango(DateTime(2026, 10, 8)), isFalse);
    });

    test('rango con solo fin queda abierto hacia atrás', () {
      final filtro = FiltroData(
        fecha: DateTime(2026, 10, 1),
        tipoRango: TipoRangoFecha.personalizado,
        fechaFin: DateTime(2026, 10, 9),
      );
      expect(filtro.fechaEnRango(DateTime(2026, 9, 1)), isTrue);
      expect(filtro.fechaEnRango(DateTime(2026, 10, 9)), isTrue);
      expect(filtro.fechaEnRango(DateTime(2026, 10, 10)), isFalse);
    });

    test('rango sin fechas no restringe nada', () {
      final filtro = FiltroData(
        fecha: DateTime(2026, 10, 1),
        tipoRango: TipoRangoFecha.personalizado,
      );
      expect(filtro.fechaEnRango(DateTime(2026, 1, 1)), isTrue);
      expect(filtro.fechaEnRango(DateTime(2026, 12, 31)), isTrue);
    });
  });

  group('FiltroData.fechaDisplayText', () {
    test('única muestra día/mes/año', () {
      final filtro = FiltroData(fecha: DateTime(2026, 10, 9));
      expect(filtro.fechaDisplayText, '9/10/2026');
    });

    test('rango abierto usa … en el extremo faltante', () {
      final soloInicio = FiltroData(
        fecha: DateTime(2026, 10, 1),
        tipoRango: TipoRangoFecha.personalizado,
        fechaInicio: DateTime(2026, 10, 9),
      );
      expect(soloInicio.fechaDisplayText, '9/10 - …');

      final soloFin = FiltroData(
        fecha: DateTime(2026, 10, 1),
        tipoRango: TipoRangoFecha.personalizado,
        fechaFin: DateTime(2026, 12, 24),
      );
      expect(soloFin.fechaDisplayText, '… - 24/12');
    });
  });

  group('FiltroData.hayFiltroActivo', () {
    test('default (hoy, sin evento ni puerta) es false', () {
      expect(FiltroData(fecha: DateTime.now()).hayFiltroActivo, isFalse);
    });

    test('con evento o puerta es true', () {
      expect(
        FiltroData(fecha: DateTime.now(), eventos: [Evento.desayuno])
            .hayFiltroActivo,
        isTrue,
      );
      expect(
        FiltroData(fecha: DateTime.now(), puertas: ['111']).hayFiltroActivo,
        isTrue,
      );
    });

    test('con otra fecha o rango es true', () {
      expect(
        FiltroData(fecha: DateTime(2026, 1, 1)).hayFiltroActivo,
        isTrue,
      );
      expect(
        FiltroData(
          fecha: DateTime.now(),
          tipoRango: TipoRangoFecha.predefinido,
        ).hayFiltroActivo,
        isTrue,
      );
    });
  });
}
