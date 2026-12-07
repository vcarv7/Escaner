import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:escaner_1/data/services/app_update_service.dart';
import 'package:escaner_1/presentation/providers/update_monitor.dart';
import 'package:escaner_1/presentation/widgets/update/update_banner_host.dart';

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
  testWidgets('sin actualización el árbol queda intacto', (tester) async {
    final monitor = UpdateMonitor();
    addTearDown(monitor.dispose);
    final navigatorKey = GlobalKey<NavigatorState>();

    await tester.pumpWidget(
      ChangeNotifierProvider<UpdateMonitor>.value(
        value: monitor,
        child: MaterialApp(
          navigatorKey: navigatorKey,
          builder: (context, child) =>
              UpdateBannerHost(navigatorKey: navigatorKey, child: child!),
          home: const Scaffold(body: Text('contenido')),
        ),
      ),
    );

    expect(find.text('contenido'), findsOneWidget);
    expect(find.byKey(const ValueKey('update_banner')), findsNothing);
  });

  testWidgets('Ver cierra la ruta encima y pide abrir la sección', (
    tester,
  ) async {
    final monitor = UpdateMonitor();
    addTearDown(monitor.dispose);
    final navigatorKey = GlobalKey<NavigatorState>();

    await tester.pumpWidget(
      ChangeNotifierProvider<UpdateMonitor>.value(
        value: monitor,
        child: MaterialApp(
          navigatorKey: navigatorKey,
          builder: (context, child) =>
              UpdateBannerHost(navigatorKey: navigatorKey, child: child!),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const Scaffold(body: Text('login')),
                  ),
                ),
                child: const Text('home'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('home'));
    await tester.pumpAndSettle();
    expect(find.text('login'), findsOneWidget);

    monitor.registrar(_check());
    await tester.pump();
    expect(find.byKey(const ValueKey('update_banner')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('update_banner_ver')));
    await tester.pumpAndSettle();

    expect(find.text('login'), findsNothing);
    expect(find.text('home'), findsOneWidget);
    expect(monitor.solicitudesVer, 1);
  });
}
