import 'package:flutter/material.dart';

enum CategoriaExercicio {
  todos('Todos', Icons.fitness_center),
  cardio('Cardio', Icons.local_fire_department_outlined),
  forca('Força', Icons.fitness_center),
  flexibilidade('Flexibilidade', Icons.favorite_border),
  hiit('HIIT', Icons.bolt_outlined);

  const CategoriaExercicio(this.rotulo, this.icone);

  final String rotulo;
  final IconData icone;
}

typedef FichaExercicio = ({
  Set<CategoriaExercicio> categorias,
  String descricao,
  String nivel,
  String musculos,
  String ilustracao,
  int segundos,
  double met,
  List<String> instrucoes,
});

// MET de referência do Compendium of Physical Activities (adultos, 2024).
const fichasExercicios = <String, FichaExercicio>{
  'Flexão de Braço': (
    ilustracao: 'flexao',
    categorias: {CategoriaExercicio.forca},
    descricao: 'Exercício fundamental para força da parte superior do corpo.',
    nivel: 'Intermediário',
    musculos: 'Peito, tríceps e ombros',
    met: 3.8,
    segundos: 35,
    instrucoes: [
      'Apoie as mãos no chão, um pouco além da largura dos ombros.',
      'Mantenha o tronco alinhado e flexione os cotovelos para baixar o peito.',
      'Empurre o chão para voltar. Apoie os joelhos se precisar reduzir a dificuldade.',
    ],
  ),
  'Agachamento': (
    ilustracao: 'agachamento',
    categorias: {CategoriaExercicio.forca},
    descricao: 'Exercício para fortalecer os membros inferiores.',
    nivel: 'Iniciante',
    musculos: 'Quadríceps e glúteos',
    met: 3.0,
    segundos: 35,
    instrucoes: [
      'Posicione os pés na largura dos ombros.',
      'Leve o quadril para trás e flexione os joelhos, mantendo-os alinhados com os pés.',
      'Pressione os pés contra o chão para se levantar.',
    ],
  ),
  'Burpee': (
    ilustracao: 'burpee',
    categorias: {CategoriaExercicio.cardio, CategoriaExercicio.hiit},
    descricao: 'Movimento de corpo inteiro para trabalhar o condicionamento.',
    nivel: 'Avançado',
    musculos: 'Quadríceps, glúteos, abdômen e ombros',
    met: 7.5,
    segundos: 25,
    instrucoes: [
      'Comece em pé com os pés na largura do quadril.',
      'Agache e apoie as mãos no chão.',
      'Leve os pés para trás até ficar em prancha alta, com a cabeça alinhada ao tronco.',
      'Traga os pés de volta para perto das mãos.',
      'Levante-se e dê um salto curto. Para reduzir o impacto, mova os pés um de cada vez e termine em pé, sem salto.',
    ],
  ),
  'Prancha': (
    ilustracao: 'prancha',
    categorias: {CategoriaExercicio.forca},
    descricao:
        'Exercício isométrico para fortalecer a região central do corpo.',
    nivel: 'Intermediário',
    musculos: 'Abdômen e ombros',
    met: 2.8,
    segundos: 25,
    instrucoes: [
      'Apoie os antebraços com os cotovelos sob os ombros.',
      'Estenda as pernas e alinhe cabeça, tronco e quadril.',
      'Mantenha a posição e respire normalmente.',
    ],
  ),
  'Abdominal': (
    ilustracao: 'abdominal',
    categorias: {CategoriaExercicio.forca},
    descricao: 'Movimento controlado para fortalecer o abdômen.',
    nivel: 'Iniciante',
    musculos: 'Abdômen',
    met: 2.8,
    segundos: 30,
    instrucoes: [
      'Deite de costas com joelhos dobrados e pés no chão.',
      'Eleve os ombros contraindo o abdômen, sem puxar o pescoço.',
      'Volte devagar até os ombros tocarem o chão.',
    ],
  ),
  'Polichinelo': (
    ilustracao: 'polichinelo',
    categorias: {CategoriaExercicio.cardio, CategoriaExercicio.hiit},
    descricao: 'Movimento aeróbico que combina saltos com elevação dos braços.',
    nivel: 'Iniciante',
    musculos: 'Quadríceps, panturrilhas e ombros',
    met: 7.5,
    segundos: 30,
    instrucoes: [
      'Comece em pé, com pés juntos e braços ao lado do corpo.',
      'Abra os pés e eleve os braços ao mesmo tempo.',
      'Retorne à posição inicial e repita em ritmo controlado.',
    ],
  ),
  'Alongamento Posterior da Coxa': (
    ilustracao: 'posterior_coxa',
    categorias: {CategoriaExercicio.flexibilidade},
    descricao:
        'Alongamento para trabalhar a mobilidade da parte de trás da coxa.',
    nivel: 'Iniciante',
    musculos: 'Posteriores da coxa',
    met: 2.3,
    segundos: 40,
    instrucoes: [
      'Sente-se e estenda uma perna, deixando a outra dobrada.',
      'Incline o tronco pela articulação do quadril até sentir tensão leve atrás da coxa.',
      'Sustente sem balanços e troque de lado na metade do tempo.',
    ],
  ),
  'Marcha com Joelhos Altos': (
    ilustracao: 'marcha',
    categorias: {CategoriaExercicio.cardio},
    descricao: 'Marcha no lugar sem saltar.',
    nivel: 'Iniciante',
    musculos: 'Flexores do quadril, quadríceps e glúteos',
    met: 3.8,
    segundos: 35,
    instrucoes: [
      'Fique em pé e comece a marchar no lugar.',
      'Eleve um joelho até uma altura confortável e leve o braço oposto à frente.',
      'Apoie o pé suavemente e alterne os lados, mantendo o tronco ereto.',
    ],
  ),
  'Boxe Sombra': (
    ilustracao: 'boxe',
    categorias: {CategoriaExercicio.cardio},
    descricao: 'Sequência de socos no ar sem equipamento.',
    nivel: 'Iniciante',
    musculos: 'Ombros, tríceps e abdômen',
    met: 5.5,
    segundos: 35,
    instrucoes: [
      'Afaste os pés, deixe um ligeiramente à frente e mantenha as mãos junto ao rosto.',
      'Estenda um braço à frente sem travar o cotovelo e gire levemente o tronco.',
      'Volte à guarda e alterne as mãos com movimentos controlados.',
    ],
  ),
  'Ponte de Glúteos': (
    ilustracao: 'ponte',
    categorias: {CategoriaExercicio.forca},
    descricao: 'Fortalece o quadril com apoio no chão.',
    nivel: 'Iniciante',
    musculos: 'Glúteos e posteriores da coxa',
    met: 3.0,
    segundos: 35,
    instrucoes: [
      'Deite de costas, dobre os joelhos e apoie os pés na largura do quadril.',
      'Pressione os pés no chão e eleve o quadril até alinhar ombros, quadril e joelhos.',
      'Baixe devagar, sem arquear a lombar, e repita.',
    ],
  ),
  'Elevação de Panturrilhas': (
    ilustracao: 'panturrilha',
    categorias: {CategoriaExercicio.forca},
    descricao: 'Fortalece as panturrilhas com o peso do corpo.',
    nivel: 'Iniciante',
    musculos: 'Gastrocnêmio e sóleo',
    met: 3.0,
    segundos: 35,
    instrucoes: [
      'Fique em pé com os pés paralelos. Use uma parede para se equilibrar se precisar.',
      'Eleve os dois calcanhares e distribua o peso na parte da frente dos pés.',
      'Desça devagar até encostar os calcanhares no chão.',
    ],
  ),
  'Alongamento de Panturrilha na Parede': (
    ilustracao: 'panturrilha_parede',
    categorias: {CategoriaExercicio.flexibilidade},
    descricao: 'Alongamento em pé com apoio na parede.',
    nivel: 'Iniciante',
    musculos: 'Panturrilha da perna de trás',
    met: 2.3,
    segundos: 40,
    instrucoes: [
      'Apoie as mãos na parede e leve um pé para trás, com os dedos apontando à frente.',
      'Dobre o joelho da frente e mantenha a perna de trás estendida e o calcanhar apoiado.',
      'Sustente uma tensão leve, sem balanços, e troque de lado na metade do tempo.',
    ],
  ),
  'Gato e Vaca': (
    ilustracao: 'gato_vaca',
    categorias: {CategoriaExercicio.flexibilidade},
    descricao: 'Alterna duas posições para mobilizar a coluna.',
    nivel: 'Iniciante',
    musculos: 'Abdômen e musculatura da coluna',
    met: 2.3,
    segundos: 40,
    instrucoes: [
      'Apoie as mãos sob os ombros e os joelhos sob o quadril.',
      'Inspire, incline a pelve e eleve levemente o peito, formando uma curva suave para baixo.',
      'Expire, arredonde as costas e abaixe a cabeça sem forçar o pescoço. Alterne lentamente.',
    ],
  ),
  'Escalador': (
    ilustracao: 'escalador',
    categorias: {CategoriaExercicio.hiit},
    descricao: 'Alterna os joelhos à frente a partir da prancha alta.',
    nivel: 'Intermediário',
    musculos: 'Flexores do quadril, abdômen e ombros',
    met: 7.5,
    segundos: 25,
    instrucoes: [
      'Comece em prancha alta com as mãos sob os ombros.',
      'Leve um joelho em direção ao peito, com o abdômen firme e o quadril estável.',
      'Volte o pé e alterne as pernas. Aumente o ritmo conforme mantiver o controle.',
    ],
  ),
  'Patinador Lateral': (
    ilustracao: 'patinador',
    categorias: {CategoriaExercicio.hiit},
    descricao: 'Transfere o peso lateralmente com um passo cruzado.',
    nivel: 'Intermediário',
    musculos: 'Glúteos e quadríceps',
    met: 6.0,
    segundos: 25,
    instrucoes: [
      'Dê um passo para o lado e flexione ligeiramente o joelho da perna de apoio.',
      'Cruze a outra perna atrás do corpo e toque o chão de leve.',
      'Impulsione-se para o outro lado e espelhe o movimento. Mantenha a transferência sem salto.',
    ],
  ),
};
