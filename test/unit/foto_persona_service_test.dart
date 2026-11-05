import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:escaner_1/core/constants/api_constants.dart';
import 'package:escaner_1/data/services/foto_persona_service.dart';

const _jpeg = <int>[0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3];

String _ruta(Directory dir, String id) =>
    '${dir.path}${Platform.pathSeparator}$id.img';

void main() {
  group('FotoPersonaService.resolverUrl', () {
    test('sin URL devuelve null', () {
      expect(FotoPersonaService.resolverUrl(null), isNull);
      expect(FotoPersonaService.resolverUrl(''), isNull);
      expect(FotoPersonaService.resolverUrl('   '), isNull);
    });

    test('resuelve las relativas contra el backend', () {
      expect(
        FotoPersonaService.resolverUrl('/f/abc?sig=1'),
        '${ApiConstants.baseUrl}f/abc?sig=1',
      );
    });

    test('deja intactas las absolutas', () {
      const url = 'https://fototeca.local/x.jpg';
      expect(FotoPersonaService.resolverUrl(url), url);
    });
  });

  group('almacén offline de fotos', () {
    late Directory dir;
    late Duration retraso;
    late List<String> llamadas;
    late FotoPersonaService service;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('fotos_test_');
      retraso = Duration.zero;
      llamadas = [];
      service = FotoPersonaService.forTesting(
        directorio: () async => dir,
        descargador: (url) async {
          llamadas.add(url);
          if (retraso > Duration.zero) {
            await Future<void>.delayed(retraso);
          }
          if (url.contains('falla')) return null;
          return Uint8List.fromList(_jpeg);
        },
      );
    });

    tearDown(() async {
      if (await dir.exists()) await dir.delete(recursive: true);
    });

    test('descarga, guarda y cargarOffline la lee sin red', () async {
      final resultado = await service.prefetch({
        'p1': '/f/p1/mini/a.jpg?exp=1&sig=x',
      });

      expect(resultado.total, 1);
      expect(resultado.descargadas, 1);
      expect(resultado.fallidas, 0);
      expect(await File(_ruta(dir, 'p1')).exists(), isTrue);
      expect(llamadas.single, startsWith('${ApiConstants.baseUrl}f/'));

      final bytes = await service.cargarOffline('p1');
      expect(bytes, isNotNull);
      expect(bytes, equals(_jpeg));
    });

    test('la misma versión no se vuelve a descargar', () async {
      await service.prefetch({'p1': '/f/p1/mini/a.jpg?exp=1'});
      llamadas.clear();

      final resultado = await service.prefetch({
        'p1': '/f/p1/mini/a.jpg?exp=999&sig=otra',
      });

      expect(resultado.saltadas, 1);
      expect(resultado.descargadas, 0);
      expect(llamadas, isEmpty);
    });

    test('si cambia el hash de la foto se vuelve a descargar', () async {
      await service.prefetch({'p1': '/f/p1/mini/a.jpg?exp=1'});
      llamadas.clear();

      final resultado = await service.prefetch({
        'p1': '/f/p1/mini/b.jpg?exp=1',
      });

      expect(resultado.descargadas, 1);
      expect(llamadas, hasLength(1));
    });

    test('una descarga fallida cuenta y no deja archivo', () async {
      final resultado = await service.prefetch({'p1': '/f/falla/a.jpg'});

      expect(resultado.fallidas, 1);
      expect(resultado.guardadas, 0);
      expect(await File(_ruta(dir, 'p1')).exists(), isFalse);
      expect(await service.cargarOffline('p1'), isNull);
    });

    test('sin fotos no toca el disco', () async {
      final resultado = await service.prefetch({});

      expect(resultado.total, 0);
      expect(resultado.fallidas, 0);
      expect(await dir.list().isEmpty, isTrue);
    });

    test('borra las fotos de personas que ya no vienen', () async {
      await service.prefetch({'p1': '/f/p1/a.jpg', 'p2': '/f/p2/a.jpg'});
      expect(await File(_ruta(dir, 'p2')).exists(), isTrue);

      await service.prefetch({'p1': '/f/p1/a.jpg'});

      expect(await File(_ruta(dir, 'p2')).exists(), isFalse);
      expect(await service.cargarOffline('p2'), isNull);
    });

    test('cancelar corta la descarga y conserva lo ya bajado', () async {
      retraso = const Duration(milliseconds: 10);
      final fotos = <String, String>{
        for (var i = 0; i < 200; i++) 'p$i': '/f/p$i/a.jpg',
      };
      var cancelar = false;

      final futuro = service.prefetch(fotos, isCancelled: () => cancelar);
      await Future<void>.delayed(const Duration(milliseconds: 40));
      cancelar = true;
      final resultado = await futuro;

      expect(resultado.cancelado, isTrue);
      expect(resultado.descargadas, greaterThan(0));
      expect(resultado.descargadas, lessThan(200));
    });

    test('cargarOffline no crea archivos ni usa red', () async {
      expect(await service.cargarOffline('inexistente'), isNull);
      expect(llamadas, isEmpty);
      expect(await File(_ruta(dir, 'inexistente')).exists(), isFalse);
    });

    test('las fotos sobreviven a reiniciar la app', () async {
      await service.prefetch({'p1': '/f/p1/a.jpg'});

      // Otra instancia simula el arranque: solo puede leer del disco.
      final reiniciado = FotoPersonaService.forTesting(
        directorio: () async => dir,
        descargador: (_) async => throw StateError('no debe descargar'),
      );

      expect(await reiniciado.cargarOffline('p1'), equals(_jpeg));

      final resultado = await reiniciado.prefetch({'p1': '/f/p1/a.jpg'});
      expect(resultado.saltadas, 1);
      expect(resultado.descargadas, 0);
    });

    test('descarga real por HTTP y valida la imagen', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((request) async {
        request.response.statusCode = HttpStatus.ok;
        request.response.headers.contentType = ContentType('image', 'jpeg');
        request.response.add(_jpeg);
        await request.response.close();
      });
      final servicioReal = FotoPersonaService.forTesting(
        directorio: () async => dir,
      );

      final resultado = await servicioReal.prefetch({
        'p1': 'http://127.0.0.1:${server.port}/foto.jpg',
      });

      expect(resultado.descargadas, 1);
      expect(resultado.fallidas, 0);
      expect(await servicioReal.cargarOffline('p1'), equals(_jpeg));
    });

    test('rechaza una respuesta que no es una imagen', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((request) async {
        request.response.headers.contentType = ContentType.html;
        request.response.write('<html>error</html>');
        await request.response.close();
      });
      final servicioReal = FotoPersonaService.forTesting(
        directorio: () async => dir,
      );

      final resultado = await servicioReal.prefetch({
        'p1': 'http://127.0.0.1:${server.port}/foto.jpg',
      });

      expect(resultado.fallidas, 1);
      expect(await servicioReal.cargarOffline('p1'), isNull);
    });
  });
}
