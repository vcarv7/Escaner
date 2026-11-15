import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../domain/entities/hoja_torpedo.dart';

/// Genera el "Modelo de Torpedos y Autorizos" en PDF.
///
/// Reproduce la plantilla oficial: carta vertical, 45 filas por hoja, una
/// cabecera con COMPLEJO / FECHA / DÍA / EVENTO / CAJERO / FIRMA / PUERTA, la
/// tabla de accesos y el pie con el total y el desglose por categoría.
///
/// La geometría está en puntos y sale de la plantilla: la tabla mide 556 de
/// ancho (612 de la carta menos 28 de margen a cada lado) y cada fila 14.2.
class PdfService {
  PdfService._();

  /// Filas de datos por hoja. La plantilla oficial tiene exactamente 45.
  static const int filasPorPagina = 45;

  /// Altura de una fila de datos.
  static const double altoFila = 14.2;

  /// Altura de la banda de cabecera de la tabla.
  static const double altoCabecera = 12;

  /// Anchos de columna de la plantilla: #, nombre, solapín, motivo, área y las
  /// seis columnas de categoría.
  static const List<double> anchosColumna = [
    18,
    158.44,
    59.41,
    79.22,
    108.93,
    22,
    22,
    22,
    22,
    22,
    22,
  ];

  static const List<String> _diasSemana = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];

  /// Hojas del reporte, una por (día, evento, puerta), cada una partida en
  /// páginas de [filasPorPagina].
  static Future<Uint8List> generatePdfBytes({
    required List<HojaTorpedo> hojas,
    required String cajero,
  }) async {
    final doc = pw.Document(title: 'Modelo de Torpedos y Autorizos');
    final regular = pw.Font.helvetica();
    final bold = pw.Font.helveticaBold();

    final estiloTitulo = pw.TextStyle(font: bold, fontSize: 12);
    final estiloCampo = pw.TextStyle(font: bold, fontSize: 8);
    final estiloValor = pw.TextStyle(font: regular, fontSize: 8);
    final estiloCabecera = pw.TextStyle(font: bold, fontSize: 5.5);
    final estiloCelda = pw.TextStyle(font: regular, fontSize: 7);
    final estiloPie = pw.TextStyle(font: bold, fontSize: 7);

    for (final hoja in hojas) {
      final totalPaginas = hoja.filas.isEmpty
          ? 1
          : (hoja.filas.length / filasPorPagina).ceil();

      for (var pagina = 0; pagina < totalPaginas; pagina++) {
        final desde = pagina * filasPorPagina;
        final hasta = (desde + filasPorPagina).clamp(0, hoja.filas.length);
        final filas = hoja.filas.sublist(desde, hasta);

        doc.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.letter,
            margin: const pw.EdgeInsets.fromLTRB(28, 20, 28, 20),
            build: (context) => pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Center(
                  child: pw.Text(
                    'MODELO DE TORPEDOS Y AUTORIZOS',
                    style: estiloTitulo,
                  ),
                ),
                pw.SizedBox(height: 6),
                _lineaCampos([
                  ('COMPLEJO: ', hoja.complejo),
                  ('FECHA: ', _fecha(hoja.fecha)),
                  ('DÍA: ', _diasSemana[hoja.fecha.weekday - 1]),
                  ('EVENTO: ', hoja.evento.displayName),
                ], estiloCampo, estiloValor),
                pw.SizedBox(height: 4),
                pw.Row(
                  children: [
                    // El cajero es libre: si el usuario es largo, se recorta
                    // en vez de desbordar la cabecera.
                    _campo('CAJERO: ', cajero, estiloCampo, estiloValor,
                        expandir: true),
                    _campo('FIRMA: ', '', estiloCampo, estiloValor),
                    _campo('PUERTA: ', hoja.puerta, estiloCampo, estiloValor),
                    pw.Text(
                      'Hoja ${pagina + 1} de $totalPaginas',
                      style: estiloCampo,
                    ),
                  ],
                ),
                pw.SizedBox(height: 8),
                _tabla(
                  filas: filas,
                  desde: desde,
                  estiloCabecera: estiloCabecera,
                  estiloCelda: estiloCelda,
                ),
                pw.SizedBox(height: 4),
                _pie(hoja, estiloPie),
              ],
            ),
          ),
        );
      }
    }

    return doc.save();
  }

  /// Cabecera de la tabla más las 45 filas (las que sobran van numeradas y
  /// vacías, como en la plantilla).
  static pw.Widget _tabla({
    required List<FilaTorpedo> filas,
    required int desde,
    required pw.TextStyle estiloCabecera,
    required pw.TextStyle estiloCelda,
  }) {
    final alineaciones = <pw.Alignment>[
      pw.Alignment.center,
      pw.Alignment.centerLeft,
      pw.Alignment.centerLeft,
      pw.Alignment.centerLeft,
      pw.Alignment.centerLeft,
      for (var i = 0; i < TipoCategoria.values.length; i++) pw.Alignment.center,
    ];

    return pw.Container(
      decoration: pw.BoxDecoration(border: pw.Border.all(width: 0.5)),
      child: pw.Column(
        children: [
          _fila(
            celdas: [
              '#',
              'NOMBRE Y APELLIDOS',
              'No. Solapín',
              'Motivo',
              'Área',
              for (final categoria in TipoCategoria.values) categoria.etiqueta,
            ],
            alineaciones: alineaciones,
            alto: altoCabecera,
            estilo: estiloCabecera,
            bordeInferior: const pw.BorderSide(width: 0.5),
          ),
          for (var i = 0; i < filasPorPagina; i++)
            _fila(
              celdas: _celdasDe(
                i < filas.length ? filas[i] : null,
                desde + i,
              ),
              alineaciones: alineaciones,
              alto: altoFila,
              estilo: estiloCelda,
              bordeInferior: i == filasPorPagina - 1
                  ? const pw.BorderSide(width: 0)
                  : const pw.BorderSide(width: 0.4),
            ),
        ],
      ),
    );
  }

  static List<String> _celdasDe(FilaTorpedo? fila, int indice) {
    final numero = '${indice + 1}';
    if (fila == null) return [numero, '', '', '', '', '', '', '', '', '', ''];

    final categorias = [
      for (final categoria in TipoCategoria.values)
        fila.categoria == categoria ? 'X' : '',
    ];

    return [
      numero,
      fila.nombre,
      fila.solapin ?? '',
      fila.motivo ?? '',
      fila.area,
      ...categorias,
    ];
  }

  static pw.Widget _fila({
    required List<String> celdas,
    required List<pw.Alignment> alineaciones,
    required double alto,
    required pw.TextStyle estilo,
    required pw.BorderSide bordeInferior,
  }) {
    return pw.Container(
      height: alto,
      decoration: pw.BoxDecoration(border: pw.Border(bottom: bordeInferior)),
      child: pw.Row(
        children: [
          for (var i = 0; i < celdas.length; i++)
            pw.Container(
              width: anchosColumna[i],
              alignment: alineaciones[i],
              padding: const pw.EdgeInsets.symmetric(horizontal: 2),
              decoration: pw.BoxDecoration(
                border: i == celdas.length - 1
                    ? null
                    : const pw.Border(right: pw.BorderSide(width: 0.4)),
              ),
              child: pw.Text(
                celdas[i],
                style: estilo,
                maxLines: 1,
                overflow: pw.TextOverflow.clip,
              ),
            ),
        ],
      ),
    );
  }

  static pw.Widget _pie(HojaTorpedo hoja, pw.TextStyle estilo) {
    return pw.Container(
      decoration: pw.BoxDecoration(border: pw.Border.all(width: 0.5)),
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      child: pw.Row(
        children: [
          pw.Text('TOTAL AUTORIZO Y TORPEDO: ${hoja.total}', style: estilo),
          pw.Spacer(),
          for (final categoria in TipoCategoria.values)
            pw.Padding(
              padding: const pw.EdgeInsets.only(left: 8),
              child: pw.Text(
                '${categoria.etiqueta} ${hoja.conteo(categoria)}',
                style: estilo,
              ),
            ),
        ],
      ),
    );
  }

  /// Campos de la cabecera con la etiqueta en negrita y el valor en normal.
  static pw.Widget _lineaCampos(
    List<(String, String)> campos,
    pw.TextStyle estiloEtiqueta,
    pw.TextStyle estiloValor,
  ) {
    return pw.Row(
      children: [
        for (final (etiqueta, valor) in campos)
          _campo(etiqueta, valor, estiloEtiqueta, estiloValor),
      ],
    );
  }

  /// Un campo de la cabecera. Con [expandir] ocupa el espacio libre y recorta
  /// el valor si no entra, en vez de desbordar la línea.
  static pw.Widget _campo(
    String etiqueta,
    String valor,
    pw.TextStyle estiloEtiqueta,
    pw.TextStyle estiloValor, {
    bool expandir = false,
  }) {
    final contenido = pw.RichText(
      text: pw.TextSpan(
        children: [
          pw.TextSpan(text: etiqueta, style: estiloEtiqueta),
          pw.TextSpan(text: valor, style: estiloValor),
        ],
      ),
      maxLines: 1,
      overflow: pw.TextOverflow.clip,
    );

    return pw.Padding(
      padding: const pw.EdgeInsets.only(right: 16),
      child: expandir ? pw.Expanded(child: contenido) : contenido,
    );
  }

  static String _fecha(DateTime fecha) =>
      '${_dosDigitos(fecha.day)}/${_dosDigitos(fecha.month)}/${fecha.year}';

  static String _dosDigitos(int valor) => valor.toString().padLeft(2, '0');
}
