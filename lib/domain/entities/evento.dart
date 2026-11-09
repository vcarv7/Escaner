enum Evento {
  desayuno('Desayuno', false),
  desayunoDoble('Desayuno', true),
  almuerzo('Almuerzo', false),
  almuerzoDoble('Almuerzo', true),
  comida('Comida', false),
  comidaDoble('Comida', true);

  final String nombre;
  final bool esDoble;

  const Evento(this.nombre, this.esDoble);

  String get displayName => esDoble ? 'Doble ${nombre.toLowerCase()}' : nombre;

  bool get isDoble => esDoble;

  /// Unidad del plan en singular: "desayuno", "almuerzo", "comida",
  /// "desayuno doble"…
  String get unidadPlan =>
      esDoble ? '${nombre.toLowerCase()} doble' : nombre.toLowerCase();

  /// Unidad del plan en plural: "desayunos", "comidas", "desayunos dobles"…
  String get unidadPlanPlural =>
      esDoble ? '${nombre.toLowerCase()}s dobles' : '${nombre.toLowerCase()}s';

  /// "1 desayuno" / "5 desayunos": elige singular o plural según la cantidad.
  String unidadPlanPara(int cantidad) =>
      cantidad.abs() == 1 ? unidadPlan : unidadPlanPlural;

  static Evento? fromString(String value) {
    final lower = value.toLowerCase();
    for (final evento in Evento.values) {
      if (evento.displayName.toLowerCase() == lower) {
        return evento;
      }
    }
    return null;
  }
}
