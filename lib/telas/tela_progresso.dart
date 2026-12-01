import 'package:flutter/material.dart';
import '../componentes/componentes_treino.dart';
import '../dados/progresso_treino.dart';

class TelaProgresso extends StatelessWidget {
  const TelaProgresso(
      {super.key, required this.objetivo, required this.progresso});

  final String objetivo;
  final ProgressoTreino progresso;

  @override
  Widget build(BuildContext context) => ListView(
        children: [
          cabecalho(
              'Meu progresso', 'Desempenho registrado neste dispositivo.'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.flag_outlined, color: roxo),
                  title: const Text('Objetivo selecionado'),
                  subtitle: Text(objetivo),
                ),
                ListTile(
                  leading: const Icon(Icons.emoji_events_outlined, color: roxo),
                  title: const Text('Treinos concluídos'),
                  trailing: Text('${progresso.concluidos}'),
                ),
                ListTile(
                  leading: const Icon(Icons.timer_outlined, color: roxo),
                  title: const Text('Tempo ativo registrado'),
                  subtitle: Text(formatarTempoTreino(progresso.segundos)),
                ),
                ListTile(
                  leading: const Icon(Icons.local_fire_department_outlined,
                      color: roxo),
                  title: const Text('Calorias estimadas'),
                  subtitle: Text(progresso.calorias == null
                      ? 'Sem estimativas registradas'
                      : '${formatarCaloriasTreino(progresso.calorias)} kcal'),
                ),
              ],
            ),
          ),
        ],
      );
}
