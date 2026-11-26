class AppConstants {
  static const String appVersion = '0.11.5';

  /// Nombre de la app. Debe coincidir con `android:label` del manifest y con
  /// el título del login. Hay un test que verifica que no se desincronicen.
  static const String appName = 'SIGA';

  /// Bloque de marca institucional: aparece en el login y en "Acerca de".
  static const String universidad = 'Universidad de las Ciencias Informáticas.';
  static const String copyright = 'XABAL. SIGA Todos los derechos reservados.';
  static const String desarrolladoPor =
      'Producto desarrollado por: Dirección de Informatización';

  /// Las tres líneas legales de Configuración → Acerca de, partidas como en
  /// el diseño: «XABAL.» cierra la primera línea y «SIGA» abre la segunda.
  static const String aboutUniversidad = '$universidad XABAL.';
  static const String aboutDerechos = 'SIGA Todos los derechos reservados.';
  static const String desarrolladoPorEtiqueta =
      'Producto desarrollado por: ';
  static const String desarrolladoPorValor = 'Dirección de Informatización';

  /// Avisos al operador cuando no hay Personas sincronizadas. Al operador no
  /// le corresponde la palabra "catálogo": solo necesita saber qué hacer.
  /// El escaneo queda bloqueado porque `processScan` marcaría cualquier
  /// solapín como "Usuario Inactivo" contra un catálogo vacío.
  static const String sinPersonasMensaje = 'Sin Personas, sincroniza primero';

  /// Avisos cuando falta la selección previa al escaneo. Cámara e ingreso
  /// manual quedan bloqueados hasta tener evento y puerta: sin ellos
  /// `registrarScan` descartaría el código en vez de registrarlo.
  static const String sinEventoMensaje = 'Selecciona un evento';
  static const String sinPuertaMensaje = 'Selecciona una puerta';

  /// Un único texto para los dos caminos que rechazan un solapín: la cámara
  /// (ScannerWidget) y el ingreso manual (HomePage). Antes cada uno tenía su
  /// propia redacción, lo que hacía que el mismo rechazo se anunciara de dos
  /// formas distintas.
  static const String solapinInvalidoMensaje = 'Solapín inválido';

  static const int minCodeLength = 5;
  static const int maxCodeLength = 15;

  /// Largo del código de barras de una tarjeta de alimentación: `TA` + 9
  /// alfanuméricos. Medido contra el servidor de preview (520 de 520 códigos
  /// activos con este formato).
  static const int longitudCodigoTarjeta = 11;

  static const int pageSize = 50;
  static const Duration scanCooldown = Duration(milliseconds: 2800);

  /// Duración de los avisos flotantes (`OverlayMessage`). Un único valor para
  /// que todos los mensajes al operador se lean al mismo ritmo.
  static const Duration avisoDuration = Duration(seconds: 8);

  /// Multiplicador de tamaño de texto de la app. Los operadores son personas
  /// mayores: se aplica ENCIMA del escalado del sistema (no lo reemplaza),
  /// así que un teléfono ya configurado con letra grande sigue escalando.
  static const double textScaleFactor = 1.18;
}