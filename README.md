# SIGA — Escáner de Solapines

Aplicación móvil Flutter para el control de acceso por solapín (códigos de barras
y QR) en los comedores de la UCI. Registra quién entró, a qué evento y por qué
puerta, y exporta la lista a Excel.

La aplicación se llama **SIGA**. Ese nombre vive en `AppConstants.appName` y debe
coincidir con el `android:label` del manifest: hay un test que falla si alguien
renombra la app en un lado y no en el otro.

> **Plataforma objetivo: Android.** La app depende de la CA corporativa de la red
> interna de la UCI y de una IP fija, y no está configurada para iOS. Ver
> [Permisos y plataforma](#permisos-y-plataforma).

## Flujo de uso

1. **Login** con usuario y contraseña del backend de alimentación. La app intenta
   recuperar la sesión al arrancar antes de mostrar la pantalla de login.
2. **Sincronizar Personas** desde Ajustes. Es la única operación que exige sesión
   porque es la única que habla con el servidor. Descarga la lista completa y la
   guarda en caché local.
3. **Seleccionar evento y puerta.** El evento se autoselecciona por la hora actual
   (desayuno 6-10, almuerzo 11-15, comida 18-22); la puerta se pide la primera vez
   y queda recordada.
4. **Escanear** con la cámara o **ingresar el código manualmente** (botón `+`).
   Ambos caminos comparten exactamente la misma validación.
5. **Recibir feedback**: visual (overlay), sonoro o háptico según la configuración.
6. **Filtrar y exportar** a Excel desde el menú lateral.

El escaneo **no funciona sin la lista de Personas sincronizada**. Con la lista
vacía, cualquier solapín se interpretaría como "Usuario Inactivo", así que la app
bloquea la cámara y el ingreso manual en lugar de dejar que el operador registre
decisiones de acceso equivocadas.

## Requisitos previos

- Flutter SDK con Dart `^3.10.7`
- Android SDK (Android es la plataforma soportada)
- JDK 17 en el PATH (lo exige `kotlinOptions.jvmTarget`)
- Android 7.0 (API 24) o superior en el dispositivo
- Acceso a la red corporativa de la UCI para hablar con el backend

## Instalación

```bash
git clone <url-repositorio>
cd escaner_1
flutter pub get
flutter run
```

## Configuración del entorno

Todo lo que apunta a un servidor vive en **un solo archivo**:
`lib/core/constants/api_constants.dart`.

```dart
static const String baseUrl = 'https://alimentacion-preview.din.uci.cu/';
static const String previewAddress = '10.11.2.55';
```

### Por qué hay un hostname y una IP separados

El DNS de la red corporativa **no resuelve** los hosts internos, así que la app
se conecta contra la IP. Pero el certificado lo emite una CA corporativa que solo
puede avalar el *hostname* `alimentacion-preview.din.uci.cu`.

La solución es separar las dos cosas:

- `baseUrl` (hostname) es contra lo que se valida el certificado.
- `previewAddress` (IP) se aplica en `main.dart` vía `setPlatformAddress()` antes
  de arrancar la app.

El certificado tiene `NameConstraints`: no abre un boquete, solo puede avalar ese
host y esa IP, nunca otro sitio.

### Certificados

El mismo certificado está en dos formatos porque Flutter los consume en capas
distintas:

| Ruta | Consumidor |
|------|-----------|
| `assets/certs/ca_corporativa.pem` | El `HttpClientAdapter` de Dart (BoringSSL) en `lib/data/services/tls/` |
| `android/app/src/main/res/raw/ca_corporativa.crt` | Android, vía `network_security_config.xml` |

En Android el `network-security-config` usa `<base-config>` y **no**
`<domain-config>`: el matching de `<domain>` es por hostname y no matchea IPs
literales, así que un `<domain-config>` con la IP nunca cargaba el certificado y el
handshake moría con `unable to get local issuer certificate`.

`lib/data/services/tls/` tiene tres archivos porque el proyecto es multiplataforma
y el API de TLS existe solo en IO:

- `tls_trust.dart` — exporta condicionalmente según la plataforma.
- `tls_trust_io.dart` — implementación real (Android/iOS).
- `tls_trust_stub.dart` — no-op para web, donde el adapter es `null`.

### Timeouts y reintentos

| Parámetro | Valor | Motivo |
|-----------|-------|--------|
| `connectTimeout` | 60 s | El endpoint de personas tarda por el peso de las fotos |
| `receiveTimeout` | 90 s | Ídem |
| `sendTimeout` | 30 s | Requests de lectura |
| `defaultPageSize` | 50 | Bajó de 200: con fotos la respuesta pasa de cientos de KB a varios MB y el backend tarda tanto que la petición moría por timeout. El backend rechaza `page_size > 200` con HTTP 400. |
| `personasSyncConcurrency` | 6 | Mantiene el servidor holgado |

El `_RetryInterceptor` reintenta **solo errores 5xx**, hasta 2 veces con backoff
exponencial (1 s, 2 s). Nunca reintenta timeouts: un `receiveTimeout` de 90 s
reintentado dos veces son casi tres minutos para terminar mostrando el mismo
error, y el operador ve la app "colgada" sin saber si crasheó.

## Autenticación

| Endpoint | Uso |
|----------|-----|
| `POST /api/v1/auth/token/` | Login |
| `POST /api/v1/auth/token/refresh/` | Renovación de access token |
| `POST /api/v1/auth/token/verify/` | Validación de token vigente |

- Al arrancar, `AuthProvider` intenta **auto-login**: verifica el token
  guardado y, si falla, intenta el refresh. Solo si ambos caen va al login.
- La sesión **no es persistente**: se guarda el `username` (para no escribirlo en
  cada arranque) y los tokens, no una promesa de sesión.
- El `AuthInterceptor` adjunta el token y el CSRF, y ante un 401 no recuperable
  limpia los tokens y dispara `SessionEvents.onExpired` para que el estado en
  memoria de la UI siga al almacenamiento.
- Cerrar sesión limpia los tokens **y aísla la lista local de Personas**: los
  datos de un operador no se mezclan con los del siguiente.

### Un 401 en el login no siempre son credenciales malas

Solo se muestra "Usuario o contraseña incorrectos" si el backend confirma el motivo
en su campo `detail` (SimpleJWT: *"No active account found with the given
credentials"*). Sin `detail`, o con HTML de un proxy o de una página de
mantenimiento, el mensaje es **"Error del servidor. Intenta más tarde."**

La diferencia importa: culpar al operador con "contraseña incorrecta" lo manda a
reintentar algo que no puede corregir.

## Sincronización de Personas

`GET /api/v1/base/personas/` devuelve la lista paginada. La sincronización:

- Descarga página a página, **6 en paralelo** tras la primera.
- Muestra **progreso inline** (página actual, total, recibidos, descartados,
  elapsed) con botón de cancelar.
- En la **misma sincronización** descarga las fotos mini de cada persona y las
  guarda en el teléfono (`<soporte>/fotos/<id>.img` + manifiesto). El avatar las
  lee del disco al escanear: no hay descarga ni espera de red en el uso diario.
- En re-syncs solo baja las fotos nuevas o cambiadas (el manifiesto compara el
  path/hash); las 6 192 fotos actuales ocupan ~24 MB y la primera descarga tarda
  ~1 minuto.
- Cancelar durante la descarga de personas **mantiene la lista anterior**;
  cancelar durante las fotos conserva las personas y las fotos ya guardadas.
- Guarda el resultado en caché local junto con los metadatos de última
  sincronización, para que la app abra con datos sin red.
- Cada persona guarda también su área (`nombreEstructura` del listado), que usa
  la exportación de la lista de accesos.
- **Cerrar sesión no borra el catálogo ni las fotos** (memoria ni disco): el
  escaneo offline sigue disponible aunque el operador cierre sesión sin querer.
  El login solo se exige para sincronizar.
- Descarta personas que llegan sin código válido (queda el conteo, que se muestra
  como informativo).

## Reglas de escaneo

### Validación del código

| Tipo | Regla |
|------|-------|
| Solapín | 5 a 15 caracteres, con al menos un dígito |
| Tarjeta | 5 a 15 caracteres, solo letras |

Ambos casos comparten el mismo mensaje unificado: **"Solapín inválido"**.

### Duplicados

Un registro se considera duplicado por la combinación **código + evento + mismo
día**. El segundo intento del mismo evento el mismo día se deniega
(`status: denied`) y se guarda como un `EventoScan` propio con su resultado.

Un escaneo legítimo de **otro evento u otro día** recalcula el estado del
registro y lo desmarca: los eventos ya registrados nunca se degradan.

### Estados

| Estado | Significado |
|--------|-------------|
| `reserved` | La Persona está en la lista y el escaneo pasa |
| `inactive` | El código no existe en la lista de Personas |
| `denied` | Segundo intento del mismo evento el mismo día |
| `notReserved` | La UI lo sabe pintar ("No reservado") pero el flujo actual no lo produce; queda para cuando exista el concepto de reserva |

`persona.categoriaResidente` distingue **Interno** (1) de **Externo** en el
mensaje al operador.

### Eventos

`Desayuno`, `Almuerzo` y `Comida`, cada uno con variante **Doble**. Se
autoseleccionan por franja horaria: desayuno 6-10, almuerzo 11-15, comida 18-22.
Fuera de esas franjas el operador debe elegirlo a mano.

### Puertas

16 puertas en 3 comedores (`domain/entities/puerta.dart`), agrupadas por comedor
en el selector.

### Ingreso manual

El botón **+** registra un código fuera del catálogo (el sync baja solo
activos): el registro nace con el **solapín como única información** — la
tarjeta muestra solo eso, sin categoría, y el export deja `Nombre` y `Área`
vacíos. Por cámara, un código desconocido sigue avisando "Usuario Inactivo"
sin registrarse.

## Datos locales y ciclo de vida

- **Almacenamiento cifrado** vía `flutter_secure_storage`: `encryptedSharedPreferences`
  en Android, Keychain con `first_unlock` en iOS.
- Se persisten los escaneos (`scanned_records`) y la papelera (`trash_records`).
- **Limpieza automática cada hora**: a los **15 días** el registro pasa a la
  papelera; a los **30 días** se elimina definitivamente. El operador recibe un
  aviso con lo movido y lo eliminado.
- La papelera permite restaurar uno por uno, restaurar todo o vaciarla.
- El feed del escáner (home) muestra solo los escaneos de **HOY del evento
  seleccionado** (máximo 3): al cambiar el día o el evento arranca vacío. Lo
  demás queda en Reporte.
- **Filtros**: fecha única, rango predefinido (hoy, ayer, últimos 7, últimos 30,
  esta semana, este mes) o rango personalizado; más filtro por evento y por
  puerta. Orden ascendente o descendente.
- **Tema claro/oscuro** y **feedback** (ninguno, sonido, vibración) persistidos en
  `shared_preferences`. El escaneo registrado usa `assets/sounds/scan_sound.mp3`
  y **por defecto suena** (el operador no tiene que configurar nada);
  los avisos fuertes (acceso denegado o usuario inactivo) suenan con
  `assets/sounds/error_sound.mp3` y vibración doble, siempre (sin depender del ajuste).
- Todos los ajustes (tema, feedback, filtros, orden) sobreviven al reinicio.

## Estructura del proyecto

```
lib/
├── main.dart                     # Arranque: logger, IP, CA, runApp
├── app.dart                      # MultiProvider + tema
├── core/
│   ├── constants/                # api_constants.dart, app_constants.dart
│   ├── errors/                   # app_exception.dart
│   ├── theme/                    # app_theme.dart
│   └── utils/                    # app_logger, date_utils, validation_utils
├── data/
│   ├── datasources/              # auth_api, persona_api
│   ├── repositories/             # persona_repository_impl.dart
│   └── services/
│       ├── api_client.dart       # Dio singleton + interceptores
│       ├── auth_interceptor.dart
│       ├── auth_token_storage.dart
│       ├── session_events.dart
│       ├── persona_cache_service.dart
│       ├── storage_service.dart  # Secure storage de escaneos y papelera
│       ├── excel_service.dart
│       ├── filter_service.dart
│       ├── auto_delete_service.dart
│       └── tls/                  # tls_trust{,_io,_stub}.dart
├── domain/
│   ├── entities/                 # evento, persona, puerta, scan_record
│   └── repositories/             # persona_repository.dart (interfaz)
└── presentation/
    ├── pages/                    # home_page, login_page, settings_page
    ├── providers/                # auth, evento, persona, puerta, scan, settings
    └── widgets/
        ├── scanner/              # scanner_widget.dart
        ├── scan_item/            # scan_record_card.dart
        ├── dialogs/              # manual, evento, filtro, logout, puerta
        ├── drawer/               # menú lateral, perfil y papelera
        ├── overlay/              # overlay_message.dart
        ├── common/               # empty_state, math_curve_loader
        ├── home_app_bar.dart, home_nav_bar.dart
        ├── solapines_list.dart
        └── sync_progress_inline.dart

test/
├── unit/                         # 9 archivos: dominio, datos, branding
├── widget/                       # 4 archivos: login, overlays, estados vacíos
└── provider/                     # 4 archivos: auth, persona, scan, sync
```

El layout es adaptativo con `LayoutBuilder`: breakpoint en 600 px y ancho máximo de
800 px, de modo que la misma UI sirve para handset, tablet y escritorio.

## Stack tecnológico

| Tecnología | Propósito |
|------------|-----------|
| Flutter / Dart 3.10 | Framework UI multiplataforma |
| Provider | Gestión de estado (`ChangeNotifier`) |
| mobile_scanner | Escaneo de códigos de barras y QR |
| dio | Cliente HTTP con interceptores |
| excel_community | Generación del XLSX de exportación |
| share_plus | Compartir el XLSX exportado |
| flutter_secure_storage | Almacenamiento cifrado de escaneos y tokens |
| shared_preferences | Ajustes del operador (tema, feedback, filtros) |
| audioplayers | Feedback sonoro |
| vibration | Feedback háptico |
| path_provider | Directorio de documentos para el XLSX |
| uuid | Identificador de cada escaneo |
| logging | Log de red en debug |

**Dev:** `flutter_test`, `mockito` + `build_runner`, `flutter_lints`,
`flutter_launcher_icons`.

> La exportación escribe en el directorio de documentos de la app y comparte con
> `share_plus`, porque Android 11+ no acepta `File` sobre las URIs que devolvía
> `FilePicker.saveFile`. `file_picker` se usa solo para **importar**: elegir el
> `.xlsx` y leerlo con `withData`.

## Exportación

En **Reporte**, el FAB **Exportar** genera un `.xlsx` con los intentos del
filtro activo. Se escribe en el directorio de documentos de la app como
`dd-MM-yyyy-lista_de_accesos.xlsx` y se abre el selector de compartir del
sistema.

El formato replica la **Lista de accesos** del Sistema Integrado de Alimentación:
una fila por intento, ordenadas por hora descendente. Incluye los intentos
denegados con la columna `Estado` (`Acceso`/`Denegado`). Columnas: `Nombre`,
`Solapín`, `Área`, `Fecha de acceso`, `Hora de acceso`, `Evento`, `Complejo`,
`Comedor`, `Puerta`, `Estado`.

- `Área` sale de `nombreEstructura` de la persona, que ya viene en el sync.
- `Complejo` y `Comedor` se derivan del número de puerta: `121` → complejo
  `CC1`, comedor `C2` (1er dígito complejo, 2do comedor).
- `Evento` usa el nombre visible (`Desayuno`, `Doble desayuno`): el sistema
  oficial registra el doble como evento hijo y lo muestra igual en esta lista.

### Importación

El FAB **Importar** (pestaña Reporte) lee un `.xlsx` o `.json` con el mismo
formato de la lista de accesos (el que exporta la app, otro operador o la web;
el JSON está documentado en [`docs/json-lista-accesos.md`](docs/json-lista-accesos.md))
y lo unifica con los escaneos locales, sin conexión: es el caso de dos
operadores en puertas distintas.

Reglas por persona + evento + día:

- No existe ese pase → entra como válido (`reserved`).
- Existe con otro pase (otra hora u otra puerta) → queda **denegado**: el
  duplicado de dos puertas se reporta en la tarjeta y en el contador del día.
- Un pase idéntico (mismo evento, día, hora al segundo y puerta) → se omite:
  reimportar una lista ya unificada no duplica ni infla denegados.

Las filas importadas son escaneos normales: entran a la lista, a los filtros y
a la exportación (que sigue llevando una sola fila por acceso válido).

## Comandos de desarrollo

```bash
flutter pub get                     # Instalar dependencias
flutter run                         # Ejecutar en modo desarrollo
flutter analyze                     # Análisis estático (lint)
flutter test                        # Suite de tests
flutter build apk --debug           # APK de debug
flutter build apk --release         # APK firmado
flutter build appbundle --release   # AAB para Google Play Store
dart run flutter_launcher_icons     # Regenerar iconos de la app
dart run build_runner build         # Regenerar mocks de Mockito
```

## Testing

17 archivos de test repartidos en tres niveles:

| Directorio | Qué cubre |
|------------|-----------|
| `test/unit/` | Dominio y datos: `scan_record`, `persona`, `validation_utils`, `app_exception`, tokens, page size, probe de auth |
| `test/widget/` | UI: login, dialog de logout, overlay de mensajes, estado vacío, progreso inline |
| `test/provider/` | Estado: `auth`, `persona`, `scan`, progreso de sincronización |

Las dependencias externas se aíslan con **mockito** (`@GenerateMocks` +
`build_runner`). Los `.mocks.dart` generados **están commiteados**, así que un
clone limpio puede correr `flutter test` sin instalar nada.

`test/unit/app_branding_test.dart` es un guard de release: verifica que
`AppConstants.appName` coincide con el `android:label` del manifest, que el patrón
del APK es `SIGA-${buildType.name}.apk`, que `AppConstants.appVersion` coincide con
la versión de `pubspec.yaml`, y que los textos al operador no dicen "catálogo".

Gradle genera `SIGA-release.apk`; Flutter lo copia a
`build/app/outputs/flutter-apk/app-release.apk`, que es la ruta que usa el CI.

## Versionado y branding

La versión vive **solo** en `pubspec.yaml` con formato `x.y.z+build`:

```yaml
version: 0.12.3+5126
```

- El sufijo `+N` es el **`versionCode` real de Android**: Flutter lo usa en la APK
  y el CI publica ese mismo par en `latest.json` (el actualizador lo compara con el
  instalado). **Debe subir en cada build publicado**; si no supera al máximo
  publicado, el pipeline falla antes de publicar.
- El nombre (`x.y.z`) sube por release. `AppConstants.appVersion` (`0.12.3`) **debe
  coincidir con el nombre de la versión en `pubspec.yaml`**. El manifest y Gradle
  no pueden usar constantes Dart, así que el valor está duplicado a propósito y
  `app_branding_test.dart` verifica que no se desincronice.
- **Salto al APK universal:** los builds split antiguos publicaban códigos con
  offset por ABI (`v7a +1000`, `arm64 +2000`, `x64 +4000`). La última versión
  split (0.12.2) dejó instalados códigos hasta **4125**. El primer APK universal
  debe superar ese máximo: por eso `0.12.3+5126` (`126 + 5000`). A partir de ahí,
  cada release sube `+1` (`5127`, `5128`…).
- Requisito mínimo: **Android 7.0 (API 24)**. El APK universal incluye
  `armeabi-v7a`, `arm64-v8a` y `x86_64`.
- `main` es la rama de entrega (el pipeline compila y publica desde ahí); DevAll se
  mantiene sincronizada para que el nombre coincida.
- El `android:label` del manifest debe ser `SIGA`.

### APK universal y compatibilidad

El CI compila **un solo APK** con las tres arquitecturas y lo publica como
`siga.apk`. `latest.json` describe ese APK de dos formas para que tanto la app
nueva como las instalaciones antiguas por ABI puedan actualizar:

```json
{
  "versionCode": 5126,
  "versionName": "0.12.3",
  "notes": "chore(release): 0.12.3+5126",
  "file": "siga.apk",
  "files": {
    "armeabi-v7a": { "file": "siga.apk", "versionCode": 5126 },
    "arm64-v8a":   { "file": "siga.apk", "versionCode": 5126 },
    "x86_64":      { "file": "siga.apk", "versionCode": 5126 }
  }
}
```

- La app **nueva** lee `file` + `versionCode` de arriba y descarga `siga.apk`.
- Las apps **antiguas** siguen leyendo `files`, eligen la entrada de su ABI y
  descargan el mismo `siga.apk`. Por eso **`files` no se puede quitar** mientras
  existan instalaciones por ABI.
- El APK universal contiene las tres ABIs, usa el mismo `applicationId`, la misma
  firma y un `versionCode` mayor: Android lo instala como **actualización** y
  conserva los datos locales.
- Si el servidor todavía publica un manifiesto antiguo (sin `file`), la app nueva
  cae al mapa `files` y sigue funcionando.
- La interfaz muestra solo el `versionName` (por ejemplo, `0.12.3`), no el
  `versionCode`, para no confundir al operador con el salto 5126.

## Release (firma de producción)

La app se firma con un keystore propio, no el de debug. Los secretos nunca se
suben: `android/key.properties` y `android/keystore/` están en `.gitignore`.

1. Generar el keystore (requiere el JDK en el PATH):

   ```bash
   keytool -genkey -v -keystore android/keystore/siga-escaner-release.keystore \
     -alias siga-escaner -keyalg RSA -keysize 2048 -validity 10000
   ```

2. Crear `android/key.properties`:

   ```properties
   storeFile=../keystore/siga-escaner-release.keystore
   storePassword=TU_PASSWORD
   keyAlias=siga-escaner
   keyPassword=TU_PASSWORD
   ```

   Gradle **falla explícitamente** si falta `key.properties` o cualquiera de los
   cuatro campos al compilar release, en lugar de compilar sin firmar. Los
   builds debug (`flutter run`, `flutter build apk --debug`) no necesitan
   `key.properties` y usan la firma de debug.

3. Build de release:

   ```bash
   flutter build apk --release          # build/app/outputs/flutter-apk/app-release.apk
   flutter build appbundle --release    # AAB para Google Play Store
   ```

   La configuración `signingConfigs.release` ya está en
   `android/app/build.gradle.kts` y lee `android/key.properties` solo cuando
   está completo. El build de release activa `isMinifyEnabled` y
   `isShrinkResources` con R8.

> **Guarda el keystore en un lugar seguro.** Si se pierde, no podrás actualizar la
> app con la misma firma.

## CI/CD en GitHub

El pipeline vive en `.github/workflows/release.yml`. El antiguo
`.gitlab-ci.yml` se retiró; GitHub Actions es el único CI del proyecto.

### Disparadores

| Evento | Efecto |
|--------|--------|
| push de un tag `v*` | compila, verifica y publica un GitHub Release |
| `workflow_dispatch` | compila y sube artefactos; con `dry_run` no crea release |

### Secretos

*Settings → Secrets and variables → Actions → **Secrets***:

| Secret | Contenido |
|--------|-----------|
| `KEYSTORE_B64` | `base64 -w0 android/keystore/siga-escaner-release.keystore` |
| `KEY_PROPERTIES_B64` | `base64 -w0 android/key.properties` |

Los secretos **no** van en la pestaña *Variables*: esa se guarda en texto plano,
no se enmascara en los logs y el workflow no la lee (`vars.*` ≠ `secrets.*`).

### Qué hace el job

1. `flutter analyze` y `flutter test`.
2. Reconstruye el keystore y `key.properties` desde los secretos y valida el
   tamaño del keystore y las 4 claves de firma.
3. `flutter build apk --release --no-pub --target-platform
   android-arm,android-arm64,android-x64` (sin `--split-per-abi`): un solo
   `app-release.apk` universal.
4. Lee con `aapt` el `versionCode` real del APK, comprueba que coincide con el
   `+N` de `pubspec.yaml`, que `minSdkVersion` es 24 y que están las tres ABIs.
5. Renombra el APK a `siga.apk`, escribe `latest.json` con `file` y `files`
   (las tres ABIs apuntan al mismo APK) y verifica la firma con `apksigner`.
6. Sube los artefactos (90 días) y crea el Release con `siga.apk` +
   `latest.json`.

### Servidor de actualizaciones

La PC de la red interna sincroniza el último release con
`~/tools/siga-apk-sync.sh` (timer de systemd cada 5 minutos) y lo sirve en
`http://10.8.46.251:8090` con `python3 -m http.server`. La sincronización:

- descarga `latest.json` y los APK que referencia (`siga.apk`);
- valida el manifiesto y no retrocede de `versionCode` (compara el máximo,
  incluidos los offsets de los splits antiguos);
- copia primero los APK y **al final** `latest.json`;
- crea los alias `siga-armeabi-v7a.apk`, `siga-arm64-v8a.apk` y
  `siga-x86_64.apk` como copias del universal, para que los enlaces manuales
  antiguos sigan funcionando.

La app consulta ese `latest.json` sola al abrirse y al volver desde segundo
plano; si el `versionCode` supera al instalado, muestra un aviso en todas las
pantallas que lleva a **Configuración → Acerca de → Actualización**. La búsqueda
manual sigue disponible ahí mismo.

### Publicar un release

```bash
# 1. Subir el +N en pubspec.yaml (por encima del máximo publicado) y el nombre
#    en app_constants.dart. Primer universal: 0.12.3+5126.
# 2. Commit y tag
git commit -am "chore(release): 0.12.3+5126"
git tag v0.12.3
git push origin main --tags
```

El job falla si el tag no coincide con `pubspec.yaml` o si el `versionCode` no
supera al máximo del release anterior (incluidos los códigos con offset por ABI).

## Permisos y plataforma

### Android (ya configurado)

`android/app/src/main/AndroidManifest.xml` declara:

```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.VIBRATE" />
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.REQUEST_INSTALL_PACKAGES" />
<uses-feature android:name="android.hardware.camera" android:required="true" />
```

Además apunta a `@xml/network_security_config`, que es quien carga la CA
corporativa.

El actualizador usa `REQUEST_INSTALL_PACKAGES` para abrir el instalador. En
Android 8.0+ la app comprueba `canRequestPackageInstalls()`; si todavía no está
permitido **Instalar apps desconocidas** para SIGA, abre esa pantalla y la UI
pide conceder el permiso y pulsar **Instalar** de nuevo. En Android 7.x el
instalador muestra el ajuste global de orígenes desconocidos.

### iOS (no configurado)

**iOS no está soportado en este momento.** `ios/Runner/Info.plist` no declara
`NSCameraUsageDescription`, así que la cámara fallaría en runtime, y falta la
excepción de App Transport Security que el backend con certificado corporativo
exige. `ios/` se conserva del template de Flutter pero no se usa.

Si alguna vez se soporta iOS hay que añadir como mínimo:

```xml
<key>NSCameraUsageDescription</key>
<string>Se requiere acceso a la cámara para escanear Solapines</string>
```

más la configuración de ATS y del certificado de la CA.

## Contribución

1. Crear una rama feature: `feature/nombre-feature`
2. Ejecutar `flutter analyze` y `flutter test` antes de commitear
3. Commits en formato Conventional Commit (`fix(sync):`, `feat(auth):`,
   `refactor(ui):`), sin atribución de IA
4. Crear un Pull Request hacia `DevAll`
5. Mantener la separación de capas (UI / Datos / Dominio)

Las ramas de largo plazo son dos: **`DevAll`** es donde aterriza el trabajo diario
—`main` va 39 commits por detrás— y **`main`** es la que se publica. Ojo:
`AGENTS.md` todavía dice que los PR van a `main`, y eso ya no describe el flujo
real.

## Convenciones de código

- **Archivos**: kebab-case (`login_page.dart`)
- **Clases**: PascalCase (`class LoginPage`)
- **Variables/Funciones**: snake_case
- Máximo 80-100 líneas por función
- Usar `const` siempre que sea posible
- Comentarios que expliquen **por qué**, no qué: el código es la explicación, el
  comentario justifica la decisión y sus trade-offs
- Textos al operador: Español, sin jerga interna. La palabra "catálogo" no se le
  muestra a nadie; hay un test que lo verifica

## Seguridad

- No hardcodear credenciales, URLs ni IPs de servidor
- Tokens y escaneos en almacenamiento cifrado, nunca en claro
- No commitear `android/key.properties`, `android/keystore/` ni el keystore
- Validar cualquier dato del servidor antes de usarlo
- Los errores de red nunca deben culpar al operador cuando el fallo es del servidor

## Licencia

MIT License. El repositorio todavía no incluye el archivo `LICENSE`.
