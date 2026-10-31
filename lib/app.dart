import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/route_observer.dart';
import 'presentation/providers/scan_provider.dart';
import 'presentation/providers/settings_provider.dart';
import 'presentation/providers/evento_provider.dart';
import 'presentation/providers/auth_provider.dart';
import 'presentation/providers/persona_provider.dart';
import 'presentation/providers/puerta_provider.dart';
import 'presentation/providers/plan_provider.dart';
import 'presentation/providers/scan_feedback_provider.dart';
import 'presentation/pages/home_page.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ScanProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()..init()),
        ChangeNotifierProvider(create: (_) => EventoProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => PersonaProvider()..init()),
        ChangeNotifierProvider(create: (_) => PuertaProvider()),
        ChangeNotifierProvider(create: (_) => PlanProvider()..init()),
        ChangeNotifierProvider(create: (_) => ScanFeedbackProvider()),
      ],
      child: MaterialApp(
        title: 'SIGA',
        theme: AppTheme.getTheme(),
        debugShowCheckedModeBanner: false,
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
            child: child!,
          );
        },
        home: const HomePage(),
      ),
    );
  }
}