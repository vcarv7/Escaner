class ApiConstants {
  /// Backend de preview (rama `preview` de backend-siga).
  ///
  /// Caddy termina el TLS en 10.11.2.55 con la CA local "SIGA Preview Local
  /// CA" (ver `Caddyfile.preview` del backend). El nombre de dominio se usa
  /// para el certificado: esa raíz está name-constrained a
  /// `alimentacion-preview.din.uci.cu` y `10.11.2.55`, nada más. La IP se
  /// aplica aparte, en `tls_trust_io.dart`, porque el DNS de la red
  /// corporativa no resuelve los hosts internos.
  static const String baseUrl = 'https://alimentacion-preview.din.uci.cu/';

  /// IP del preview. La resuelve `setPlatformAddress` al arrancar.
  static const String previewAddress = '10.11.2.55';
  static const String authLogin = '/api/v1/auth/token/';
  static const String authRefresh = '/api/v1/auth/token/refresh/';
  static const String authVerify = '/api/v1/auth/token/verify/';
  static const String personas = '/api/v1/base/personas/';

  /// Nomenclador de categorías de persona. Se descarga dentro de la misma
  /// sincronización de personas, sin botón ni fase propia: el `categoria` que
  /// trae cada persona es un id y sin este catálogo no se puede clasificar.
  static const String categorias = '/api/v1/base/categorias/';

  /// Catálogo de tarjetas de alimentación.
  ///
  /// Es una credencial aparte del solapín: el operador la escanea igual, pero
  /// el código de barras es el de la tarjeta y su catálogo viaja por otro
  /// endpoint (el de cajero). Se descarga en la MISMA sincronización que las
  /// personas, en su propia fase.
  static const String tarjetas = '/api/v1/cajero/tarjeta-alimentacion/';

  /// Registros por página para las tarjetas. Sin fotos pesan poco (la página
  /// completa ronda los 50 KB) y el servidor de preview sirve las 520 activas
  /// en tres páginas de 200.
  static const int tarjetasPageSize = 200;

  /// Tope de seguridad de páginas de tarjetas: si el backend devolviera `next`
  /// apuntando a sí mismo, el bucle termina igual.
  static const int tarjetasMaxPaginas = 30;

  /// Registros por página para el nomenclador de categorías. El backend topa
  /// `page_size` en 200; con 13 categorías en producción sobra una página.
  static const int categoriasPageSize = 200;

  /// Tope de seguridad de páginas del nomenclador: si el backend devolviera
  /// `next` apuntando a sí mismo, el bucle terminaría igual.
  static const int categoriasMaxPaginas = 10;


  /// Registros por página solicitados al descargar personas.
  ///
  /// El backend la valida con un tope propio: peticiones con `page_size > 200`
  /// devuelven HTTP 400 (`El tamaño de página no puede ser mayor que 200.`).
  ///
  /// Bajó de 200 a 50 porque las personas ahora incluyen foto. Con 200 la
  /// respuesta pasa de cientos de KB a varios MB, el backend tarda en armarla
  /// y la petición moría por timeout. 50 mantiene el payload por debajo del
  /// límite de tiempo a costa de más viajes.
  static const int defaultPageSize = 50;

  /// Páginas descargadas en paralelo tras la primera. 6 mantiene el servidor
  /// holgado; el _RetryInterceptor puede multiplicar la carga ante un 5xx.
  static const int personasSyncConcurrency = 6;

  /// El endpoint de personas tarda por el peso de las fotos: 20s ya no
  /// alcanzan y la sincronización moría siempre en el primer request.
  static const Duration connectTimeout = Duration(seconds: 60);
  static const Duration receiveTimeout = Duration(seconds: 90);
  static const Duration sendTimeout = Duration(seconds: 30);
}