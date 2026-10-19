import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/core/constants/app_constants.dart';
import 'package:escaner_1/core/utils/scan_gate.dart';
import 'package:escaner_1/domain/entities/evento.dart';

void main() {
  group('mensajeBloqueoEscaneo', () {
    test('sin catálogo pide sincronizar aunque falten evento y puerta', () {
      expect(
        mensajeBloqueoEscaneo(
          catalogoListo: false,
          eventoListo: false,
          puertaLista: false,
        ),
        equals(AppConstants.sinPersonasMensaje),
      );
    });

    test('con catálogo pero sin evento pide el evento aunque falte la puerta', () {
      expect(
        mensajeBloqueoEscaneo(
          catalogoListo: true,
          eventoListo: false,
          puertaLista: false,
        ),
        equals(AppConstants.sinEventoMensaje),
      );
    });

    test('con catálogo y evento pero sin puerta pide la puerta', () {
      expect(
        mensajeBloqueoEscaneo(
          catalogoListo: true,
          eventoListo: true,
          puertaLista: false,
        ),
        equals(AppConstants.sinPuertaMensaje),
      );
    });

    test('con catálogo, evento y puerta no hay bloqueo', () {
      expect(
        mensajeBloqueoEscaneo(
          catalogoListo: true,
          eventoListo: true,
          puertaLista: true,
        ),
        isNull,
      );
    });

    test('el plan pendiente manda antes que la puerta', () {
      expect(
        mensajeBloqueoEscaneo(
          catalogoListo: true,
          eventoListo: true,
          puertaLista: false,
          planMensaje: mensajeBloqueoPlan(Evento.desayuno, null),
        ),
        'Crea el plan de Desayuno para escanear',
      );
    });

    test('con plan creado y restantes, la carencia vuelve a ser la puerta', () {
      expect(
        mensajeBloqueoEscaneo(
          catalogoListo: true,
          eventoListo: true,
          puertaLista: false,
          planMensaje: mensajeBloqueoPlan(Evento.desayuno, 10),
        ),
        equals(AppConstants.sinPuertaMensaje),
      );
    });
  });

  group('mensajeBloqueoPlan', () {
    test('sin plan pide crearlo', () {
      expect(
        mensajeBloqueoPlan(Evento.desayuno, null),
        'Crea el plan de Desayuno para escanear',
      );
    });

    test('agotado avisa y sugiere ampliar o cambiar de evento', () {
      expect(
        mensajeBloqueoPlan(Evento.almuerzo, 0),
        'Plan de Almuerzo agotado · agrega más o cambia de evento',
      );
    });

    test('con restantes no bloquea', () {
      expect(mensajeBloqueoPlan(Evento.desayuno, 5), isNull);
    });

    test('sin evento no hay mensaje de plan', () {
      expect(mensajeBloqueoPlan(null, null), isNull);
    });
  });
}
