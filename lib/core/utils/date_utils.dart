class DateUtils {
  static String formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString().substring(2);
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day/$month/$year $hour:$minute';
  }

  /// Fecha de la lista de accesos: dd/MM/yyyy con año completo, como el
  /// reporte oficial del Sistema Integrado de Alimentación.
  static String formatDateOnly(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  /// Hora de la lista de accesos: HH:mm:ss, como el reporte oficial.
  static String formatTimeOnly(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    final second = date.second.toString().padLeft(2, '0');
    return '$hour:$minute:$second';
  }

  /// Nombre base del archivo exportado: dd-MM-yyyy-lista_de_accesos, el mismo
  /// patrón del reporte oficial.
  static String getListaAccesosFileName() {
    final now = DateTime.now();
    final day = now.day.toString().padLeft(2, '0');
    final month = now.month.toString().padLeft(2, '0');
    return '$day-$month-${now.year}-lista_de_accesos';
  }
}
