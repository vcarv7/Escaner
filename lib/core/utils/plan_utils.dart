/// Umbral de comidas disponibles que dispara la alerta del plan.
const int umbralPocasComidas = 10;

/// true cuando quedan comidas disponibles pero menos de [umbralPocasComidas].
///
/// Un plan agotado (0) no es "pocas": se muestra como agotado.
bool hayPocasComidas(int? restantes) =>
    restantes != null && restantes > 0 && restantes < umbralPocasComidas;
