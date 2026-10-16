import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/core/constants/app_constants.dart';
import 'package:escaner_1/core/utils/scan_gate.dart';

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
  });
}
