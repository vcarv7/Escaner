import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/data/services/person_photo_service.dart';
import 'package:escaner_1/presentation/widgets/scan_item/person_avatar.dart';

void main() {
  tearDown(() {
    PersonPhotoService.instance = PersonPhotoService();
  });

  Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

  PersonAvatar avatar({String nombre = 'Pedro Pérez', String? fotoUrl}) =>
      PersonAvatar(
        nombre: nombre,
        fotoUrl: fotoUrl,
        backgroundColor: const Color(0xFFEEEEEE),
        foregroundColor: const Color(0xFF222222),
        fallbackIcon: Icons.person_outline,
      );

  test('inicialesDe: primeras letras de cada palabra, máximo 2', () {
    expect(inicialesDe('Pedro Pérez'), 'PP');
    expect(inicialesDe('José Luis Pérez'), 'JL');
    expect(inicialesDe('  Ana '), 'A');
    expect(inicialesDe(''), '');
  });

  testWidgets('sin foto muestra iniciales', (tester) async {
    await tester.pumpWidget(wrap(avatar()));

    expect(find.text('PP'), findsOneWidget);
    expect(find.byIcon(Icons.person_outline), findsNothing);
  });

  testWidgets('sin nombre muestra el icono de respaldo', (tester) async {
    await tester.pumpWidget(wrap(avatar(nombre: '')));

    expect(find.byIcon(Icons.person_outline), findsOneWidget);
  });

  testWidgets('con foto muestra la imagen descargada', (tester) async {
    final pngBytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
    );
    PersonPhotoService.instance = PersonPhotoService(
      fetch: (url) async => Uint8List.fromList(pngBytes),
    );

    await tester.pumpWidget(wrap(avatar(fotoUrl: 'https://x/f.jpg')));
    await tester.pump();
    await tester.pump();

    expect(find.byType(Image), findsOneWidget);
    expect(find.text('PP'), findsNothing);
  });

  testWidgets('si la foto falla, cae a iniciales', (tester) async {
    PersonPhotoService.instance = PersonPhotoService(fetch: (_) async => null);

    await tester.pumpWidget(wrap(avatar(fotoUrl: 'https://x/f.jpg')));
    await tester.pump();
    await tester.pump();

    expect(find.text('PP'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });
}
