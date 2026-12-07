import 'package:flutter/material.dart';

import '../dados/exercicios.dart';

class IlustracaoExercicio extends StatelessWidget {
  const IlustracaoExercicio({
    super.key,
    required this.nome,
    required this.ficha,
  });

  final String nome;
  final FichaExercicio ficha;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/exercicios/${ficha.ilustracao}.png',
      fit: BoxFit.contain,
      semanticLabel: 'Etapas de $nome com destaque para ${ficha.musculos}.',
      errorBuilder: (context, error, stackTrace) => const Text(
        'Ilustração indisponível. Consulte os passos do exercício.',
      ),
    );
  }
}
