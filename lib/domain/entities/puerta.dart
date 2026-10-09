class Puerta {
  final String numero;
  final String complejo;

  const Puerta({required this.numero, required this.complejo});
}

class PuertaService {
  static const List<Puerta> puertas = [
    Puerta(numero: '111', complejo: 'Complejo 1'),
    Puerta(numero: '112', complejo: 'Complejo 1'),
    Puerta(numero: '121', complejo: 'Complejo 1'),
    Puerta(numero: '122', complejo: 'Complejo 1'),
    Puerta(numero: '131', complejo: 'Complejo 1'),
    Puerta(numero: '132', complejo: 'Complejo 1'),
    Puerta(numero: '221', complejo: 'Complejo 2'),
    Puerta(numero: '222', complejo: 'Complejo 2'),
    Puerta(numero: '241', complejo: 'Complejo 2'),
    Puerta(numero: '242', complejo: 'Complejo 2'),
    Puerta(numero: '311', complejo: 'Complejo 3'),
    Puerta(numero: '312', complejo: 'Complejo 3'),
    Puerta(numero: '321', complejo: 'Complejo 3'),
    Puerta(numero: '322', complejo: 'Complejo 3'),
    Puerta(numero: '331', complejo: 'Complejo 3'),
    Puerta(numero: '332', complejo: 'Complejo 3'),
  ];

  static List<String> get complejos =>
      puertas.map((p) => p.complejo).toSet().toList()..sort();

  static List<Puerta> getPuertasPorComplejo(String complejo) =>
      puertas.where((p) => p.complejo == complejo).toList();
}
