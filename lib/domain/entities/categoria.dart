/// Categoría de persona del nomenclador (`/api/v1/base/categorias/`).
///
/// El nombre es la única clave estable: los ids del nomenclador los edita el
/// admin, así que no se pueden hardcodear. El backend hace lo mismo para
/// resolver la categoría "Torpedo": busca por nombre y usa un id de respaldo
/// solo si el nombre no aparece.
class Categoria {
  final int id;
  final String nombre;

  const Categoria({required this.id, required this.nombre});

  /// Clave de comparación: sin espacios y en minúsculas.
  ///
  /// En producción los nombres llegan en minúscula ("visitante", "estudiante")
  /// y el seed de QA los crea capitalizados ("Estudiante"), así que comparar
  /// exacto perdería filas del reporte.
  String get clave => nombre.trim().toLowerCase();

  factory Categoria.fromJson(Map<String, dynamic> json) => Categoria(
    id: json['id'] as int? ?? 0,
    nombre: json['nombre']?.toString() ?? '',
  );

  Map<String, dynamic> toJson() => {'id': id, 'nombre': nombre};

  @override
  String toString() => 'Categoria($id, $nombre)';
}
