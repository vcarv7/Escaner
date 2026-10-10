import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/data/services/person_photo_service.dart';

void main() {
  test('normaliza relativas contra el baseUrl y deja las absolutas', () {
    expect(
      PersonPhotoService.normalizarUrl('/media/f.jpg'),
      'https://alimentacion-preview.din.uci.cu/media/f.jpg',
    );
    expect(
      PersonPhotoService.normalizarUrl('https://otro.com/f.jpg'),
      'https://otro.com/f.jpg',
    );
    expect(PersonPhotoService.normalizarUrl('   '), isNull);
    expect(PersonPhotoService.normalizarUrl(null), isNull);
  });

  test('cachea: la misma URL no se descarga dos veces', () async {
    var llamadas = 0;
    final service = PersonPhotoService(fetch: (url) async {
      llamadas++;
      return Uint8List.fromList([1, 2, 3]);
    });

    final primera = await service.load('/media/f.jpg');
    final segunda = await service.load('/media/f.jpg');

    expect(llamadas, 1);
    expect(primera, isNotNull);
    expect(segunda, same(primera));
  });

  test('si el fetch falla o devuelve vacío, retorna null sin romper', () async {
    final nulo = PersonPhotoService(fetch: (_) async => null);
    final vacio = PersonPhotoService(fetch: (_) async => Uint8List(0));

    expect(await nulo.load('/x.jpg'), isNull);
    expect(await vacio.load('/x.jpg'), isNull);
  });
}
