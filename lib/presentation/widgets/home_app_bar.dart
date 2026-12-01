import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/scanner_theme.dart';
import '../../core/utils/text_fit_utils.dart';
import '../../domain/entities/evento.dart';
import '../providers/evento_provider.dart';
import '../providers/puerta_provider.dart';
import 'dialogs/evento_selector_dialog.dart';
import 'dialogs/puerta_selector_dialog.dart';

/// Barra superior única de la app: la misma marca, alto y espaciado en las tres
/// pestañas (Cajero, Reporte y Configuración).
///
/// La marca (logo + SIGA) es fija. En el Cajero, la derecha muestra los chips
/// de evento y puerta; Reporte aporta sus filtros por [extraActions] y
/// Configuración aporta el avatar de cuenta. Así la barra se siente igual al
/// cambiar de pestaña aunque cada página tenga sus propias acciones.
class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Muestra los chips de evento y puerta (solo en el Cajero).
  final bool showContext;

  /// Acciones propias de la página actual (p. ej. los filtros de Reporte).
  final List<Widget> extraActions;

  const HomeAppBar({
    super.key,
    this.showContext = false,
    this.extraActions = const [],
  });

  static const double _height = 64;

  /// Tamaño único de los íconos de acción del AppBar (chips del Cajero y
  /// filtros de Reporte) para que las pestañas se vean iguales.
  static const double actionIconSize = 28;

  /// Separaciones de la fila del Cajero.
  static const double _gapMarca = 10;
  static const double _gapChips = 8;
  static const double _aireDerecha = 4;

  /// Relleno horizontal de los chips (8 a cada lado).
  static const double _paddingChip = 16;

  /// Lo que ocupa el ícono de un chip: 28 dp de ícono + 6 de separación.
  static const double _anchoIconoChip = 34;

  /// Medidas de la marca: logo de 32 dp y 8 de separación con el texto.
  static const double _anchoLogo = 32;
  static const double _gapLogo = 8;

  /// Ancho máximo del chip de puerta: con 3 dígitos no lo alcanza, pero
  /// evita que una puerta larga desborde la fila.
  static const double _anchoMaxPuerta = 96;

  /// Tamaños que puede tomar el texto del chip de evento, del más grande al
  /// más pequeño. El piso es 12 (caption): por debajo ya no se lee.
  static const List<double> _pasosEvento = [
    AppTypography.title,
    AppTypography.body,
    AppTypography.meta,
    AppTypography.caption,
  ];

  /// Tamaños a los que puede bajar el número de puerta. Solo se usa si el
  /// evento no entra ni al mínimo: el número es corto, pero cede ancho antes
  /// que dejar el nombre del evento a medias.
  static const List<double> _pasosPuerta = [
    AppTypography.body,
    AppTypography.meta,
    AppTypography.caption,
  ];

  /// Estilo del texto de los chips. Se mide con este mismo estilo para que
  /// el tamaño elegido sea el que realmente se pinta.
  static const TextStyle _estiloChip = TextStyle(
    fontSize: AppTypography.title,
    fontWeight: FontWeight.w700,
    color: Color(0xFF334155),
  );

  /// Estilo del texto de la marca ("SIGA").
  static const TextStyle _estiloMarca = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    color: ScannerTheme.ink,
  );

  @override
  Size get preferredSize => const Size.fromHeight(_height);

  @override
  Widget build(BuildContext context) {
    final evento = context.watch<EventoProvider>().eventoActual;
    final puerta = context.watch<PuertaProvider>();

    // Sin chips, el título es la marca y se puede encoger para dejar sitio a
    // las acciones. Con chips, la fila se mide para que el texto del evento
    // entre entero sin llegar a recortarse.
    final titulo = showContext
        ? LayoutBuilder(
            builder: (context, constraints) => _buildContexto(
              context,
              constraints.maxWidth,
              evento: evento,
              puerta: puerta,
            ),
          )
        : const _Marca();

    return AppBar(
      centerTitle: false,
      titleSpacing: 16,
      toolbarHeight: _height,
      elevation: 0,
      scrolledUnderElevation: 0,
      // La AppBar se queda blanca, sobre el fondo gris global.
      backgroundColor: AppTheme.lightSurface,
      surfaceTintColor: Colors.transparent,
      title: titulo,
      actions: [...extraActions, const SizedBox(width: 4)],
    );
  }

  /// Fila del Cajero: marca, evento y puerta.
  ///
  /// La marca nunca cambia de tamaño. El texto del evento ("Doble desayuno")
  /// es el que baja hasta que entra en el hueco que le queda; si ni al
  /// mínimo cabe, el número de puerta cede ancho y baja con ella. Nunca hay
  /// desplazamiento: si de todo eso no cupiera, el texto se recorta con
  /// puntos suspensivos.
  Widget _buildContexto(
    BuildContext context,
    double anchoDisponible, {
    required Evento? evento,
    required PuertaProvider puerta,
  }) {
    final textScaler = MediaQuery.textScalerOf(context);
    final textoEvento = evento?.displayName ?? 'Evento';
    final textoPuerta = puerta.puertaSeleccionada ?? '—';
    final conIconoEvento = evento == null;
    final conIconoPuerta = puerta.puertaSeleccionada == null;

    // Estilo efectivo del chip: el que hereda la fuente del tema. Se mide
    // con este mismo estilo, que es el que va a pintar el texto.
    final estilo = DefaultTextStyle.of(context).style.merge(_estiloChip);

    // Anchos que no se tocan: la marca y el chip de puerta.
    final anchoMarca = _anchoLogo +
        _gapLogo +
        TextFitUtils.ancho(
          'SIGA',
          fontSize: _estiloMarca.fontSize!,
          style: DefaultTextStyle.of(context).style.merge(_estiloMarca),
          textScaler: textScaler,
        );

    // Lo que le queda a los chips, ya descontada la marca.
    final anchoChips =
        anchoDisponible - anchoMarca - _gapMarca - _aireDerecha;

    /// Hueco para el texto del evento con la puerta a [tamano].
    double presupuestoEvento(double tamano) {
      final anchoPuerta = math.min(
        _paddingChip +
            (conIconoPuerta ? _anchoIconoChip : 0) +
            TextFitUtils.ancho(
              textoPuerta,
              fontSize: tamano,
              style: estilo,
              textScaler: textScaler,
            ),
        _anchoMaxPuerta,
      );
      return anchoChips -
          _gapChips -
          anchoPuerta -
          _paddingChip -
          (conIconoEvento ? _anchoIconoChip : 0);
    }

    var tamanoPuerta = AppTypography.title;

    bool cabe(double tamano) =>
        TextFitUtils.ancho(
          textoEvento,
          fontSize: tamano,
          style: estilo,
          textScaler: textScaler,
        ) <=
        presupuestoEvento(tamanoPuerta);

    // 1) El evento baja de tamaño hasta que entra.
    var tamanoEvento = _pasosEvento.last;
    for (final paso in _pasosEvento) {
      tamanoEvento = paso;
      if (cabe(paso)) break;
    }

    // 2) Si ni al mínimo entra, la puerta cede ancho y su número baja con
    // ella. El nombre del evento se lee entero antes que el número de puerta.
    if (!cabe(tamanoEvento)) {
      for (final paso in _pasosPuerta) {
        tamanoPuerta = paso;
        if (cabe(tamanoEvento)) break;
      }
    }

    return Row(
      children: [
        const _Marca(),
        const SizedBox(width: _gapMarca),
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: _ChipContexto(
                  key: const ValueKey('chip_evento'),
                  icono: conIconoEvento ? Icons.restaurant : null,
                  texto: textoEvento,
                  estilo: estilo,
                  tamanoTexto: tamanoEvento,
                  etiqueta: evento == null
                      ? 'Seleccionar evento'
                      : 'Cambiar evento: ${evento.displayName}',
                  onTap: () => EventoSelectorDialog.show(context),
                ),
              ),
              const SizedBox(width: _gapChips),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _anchoMaxPuerta),
                child: _ChipContexto(
                  key: const ValueKey('chip_puerta'),
                  icono: conIconoPuerta ? Icons.door_front_door : null,
                  texto: textoPuerta,
                  estilo: estilo,
                  tamanoTexto: tamanoPuerta,
                  etiqueta: puerta.puertaSeleccionada == null
                      ? 'Seleccionar puerta'
                      : 'Cambiar puerta: ${puerta.puertaSeleccionada}',
                  onTap: () async {
                    final seleccion = await PuertaSelectorDialog.show(
                      context,
                      initialPuerta: puerta.puertaSeleccionada,
                    );
                    if (seleccion != null) {
                      puerta.seleccionarPuerta(seleccion);
                    }
                  },
                ),
              ),
            ],
          ),
        ),
        // Aire a la derecha: el último chip no debe tocar el borde.
        const SizedBox(width: _aireDerecha),
      ],
    );
  }
}

/// Marca fija de la app: logo + "SIGA".
class _Marca extends StatelessWidget {
  const _Marca();

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // El PNG tiene fondo blanco opaco: el círculo blanco lo funde.
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            clipBehavior: Clip.antiAlias,
            child: Image.asset(
              'assets/images/logo.png',
              key: const ValueKey('app_brand_logo'),
              fit: BoxFit.cover,
              semanticLabel: 'SIGA',
            ),
          ),
          const SizedBox(width: 8),
          const Text(
            'SIGA',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              color: ScannerTheme.ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// Chip de contexto: fondo transparente, altura mínima de 44 dp y texto en una
/// línea con elipsis. Al no tener relleno se lee como una acción más del
/// AppBar. El ícono de 28 dp solo se muestra como affordance cuando todavía no
/// hay selección (así iguala visualmente a los íconos del nav y no le roba
/// ancho al valor elegido).
class _ChipContexto extends StatelessWidget {
  final IconData? icono;
  final String texto;
  final String etiqueta;
  final VoidCallback onTap;

  /// Estilo efectivo del texto (el que hereda la fuente del tema).
  final TextStyle estilo;

  /// Tamaño del texto: baja cuando el valor es largo y la fila viene angosta.
  final double tamanoTexto;

  const _ChipContexto({
    super.key,
    required this.icono,
    required this.texto,
    required this.etiqueta,
    required this.onTap,
    required this.estilo,
    this.tamanoTexto = AppTypography.title,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: etiqueta,
      child: Material(
        // Sin fondo ni borde: se leen como acciones planas del AppBar, igual
        // que los filtros de Reporte.
        color: Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icono != null) ...[
                    Icon(
                      icono,
                      size: HomeAppBar.actionIconSize,
                      color: ScannerTheme.brand700,
                    ),
                    const SizedBox(width: 6),
                  ],
                  // El texto es el que manda: si la barra viene angosta se
                  // achica hasta que entra; solo si de verdad no cabe, se
                  // recorta con puntos suspensivos.
                  Flexible(
                    child: Text(
                      texto,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: estilo.copyWith(fontSize: tamanoTexto),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
