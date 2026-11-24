import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Destino de una exportación: dónde se guarda el archivo y cómo se comparte.
///
/// `exportarSolapines` depende de esta interfaz para que los tests de
/// integración verifiquen el archivo generado sin abrir la hoja de compartir
/// del dispositivo.
abstract class ExportTarget {
  /// Escribe [bytes] con [fileName] y devuelve la ruta final, o null si falla.
  Future<String?> save(Uint8List bytes, String fileName);

  /// Comparte el archivo ya guardado en [filePath].
  Future<void> share(
    String filePath, {
    required String mimeType,
    required String text,
  });
}

/// Destino real: documentos de la app + hoja de compartir del sistema.
class ShareExportTarget implements ExportTarget {
  const ShareExportTarget();

  @override
  Future<String?> save(Uint8List bytes, String fileName) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final filePath = '${dir.path}/$fileName';
      await File(filePath).writeAsBytes(bytes);
      return filePath;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> share(
    String filePath, {
    required String mimeType,
    required String text,
  }) async {
    await Share.shareXFiles(
      [XFile(filePath, mimeType: mimeType)],
      text: text,
    );
  }
}
