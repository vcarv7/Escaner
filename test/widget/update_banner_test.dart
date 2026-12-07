import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:escaner_1/data/services/app_update_service.dart';
import 'package:escaner_1/presentation/widgets/update/update_banner.dart';

UpdateCheck _check() => const UpdateCheck(
  manifest: UpdateManifest(
    versionCode: 1103,
    versionName: '0.9.1',
    files: {
      'armeabi-v7a': UpdateApk(file: 'siga-armeabi-v7a.apk', versionCode: 1103),
    },
    notes: '',
  ),
  installed: InstalledVersion(versionCode: 1102, versionName: '0.9.0'),
  versionCode: 1103,
  available: true,
  apkUrl: 'http://servidor/siga-armeabi-v7a.apk',
);

void main() {
  testWidgets('sin actualización no ocupa espacio', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UpdateBanner(check: null, onVer: () {}, onDescartar: () {}),
        ),
      ),
    );

    expect(find.byKey(const ValueKey('update_banner')), findsNothing);
  });

  testWidgets('muestra la versión nueva y las dos acciones', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UpdateBanner(check: _check(), onVer: () {}, onDescartar: () {}),
        ),
      ),
    );

    expect(find.byKey(const ValueKey('update_banner')), findsOneWidget);
    expect(find.text('Nueva versión 0.9.1'), findsOneWidget);
    expect(find.byKey(const ValueKey('update_banner_ver')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('update_banner_descartar')),
      findsOneWidget,
    );
  });

  testWidgets('Ver y descartar disparan sus callbacks', (tester) async {
    var ver = 0;
    var descartar = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UpdateBanner(
            check: _check(),
            onVer: () => ver++,
            onDescartar: () => descartar++,
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('update_banner_ver')));
    expect(ver, 1);

    await tester.tap(find.byKey(const ValueKey('update_banner_descartar')));
    expect(descartar, 1);
  });

  testWidgets('entra a 320 dp con la escala 1.18', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.18)),
            child: UpdateBanner(
              check: _check(),
              onVer: () {},
              onDescartar: () {},
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('update_banner')), findsOneWidget);
    expect(find.byKey(const ValueKey('update_banner_ver')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('update_banner_descartar')),
      findsOneWidget,
    );
  });
}
