import 'package:material_ui/material_ui.dart';
// Material trae su propio `GlobalMaterialLocalizations`; de las localizaciones
// de Flutter solo hace falta el delegate de widgets.
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/route_observer.dart';
import 'data/services/export_target.dart';
import 'presentation/providers/scan_provider.dart';
import 'presentation/providers/settings_provider.dart';
import 'presentation/providers/evento_provider.dart';
import 'presentation/providers/auth_provider.dart';
import 'presentation/providers/persona_provider.dart';
import 'presentation/providers/puerta_provider.dart';
import 'presentation/providers/plan_provider.dart';
import 'presentation/providers/tarjeta_provider.dart';
import 'presentation/providers/update_monitor.dart';
import 'presentation/pages/home_page.dart';
import 'presentation/widgets/update/update_banner_host.dart';

class App extends StatefulWidget {
  /// Providers alternativos para tests de integración. Si es null se usa el
  /// conjunto real de la app.
  final List<SingleChildWidget>? providers;

  /// Pantalla inicial alternativa; por defecto, `HomePage`.
  final Widget? home;

  const App({super.key, this.providers, this.home});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  List<SingleChildWidget> _providersPorDefecto() => [
        ChangeNotifierProvider(create: (_) => ScanProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()..init()),
        ChangeNotifierProvider(create: (_) => EventoProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => PersonaProvider()..init()),
        // Catálogo de tarjetas: viaja aparte del de personas pero se descarga
        // con la misma acción de sincronización.
        ChangeNotifierProvider(create: (_) => TarjetaProvider()..init()),
        ChangeNotifierProvider(create: (_) => PuertaProvider()),
        ChangeNotifierProvider(create: (_) => PlanProvider()..init()),
        Provider<ExportTarget>(create: (_) => const ShareExportTarget()),
        // Consulta silenciosa al abrir la app y al volver al primer plano.
        ChangeNotifierProvider(create: (_) => UpdateMonitor()..start()),
      ];

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: widget.providers ?? _providersPorDefecto(),
      child: MaterialApp(
        navigatorKey: _navigatorKey,
        title: 'SIGA',
        theme: AppTheme.getTheme(),
        debugShowCheckedModeBanner: false,
        // La app es solo español: esto traduce los widgets internos de
        // Flutter (date pickers, menús, tooltips y semántica).
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('es')],
        locale: const Locale('es'),
        navigatorObservers: [routeObserver],
        builder: (context, child) {
          final media = MediaQuery.of(context);
          // Escalado propio (personas mayores) multiplicado por el del
          // sistema: nunca se pisa el ajuste de accesibilidad del equipo.
          final systemFactor = media.textScaler.scale(16) / 16;
          return MediaQuery(
            data: media.copyWith(
              textScaler: TextScaler.linear(
                systemFactor * AppConstants.textScaleFactor,
              ),
            ),
            child: UpdateBannerHost(
              navigatorKey: _navigatorKey,
              child: child!,
            ),
          );
        },
        home: widget.home ?? const HomePage(),
      ),
    );
  }
}
