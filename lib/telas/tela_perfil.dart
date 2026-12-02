import 'package:flutter/material.dart';
import '../componentes/componentes_treino.dart';
import '../dados/progresso_treino.dart';

class TelaPerfil extends StatelessWidget {
  const TelaPerfil({
    super.key,
    required this.nome,
    required this.email,
    required this.idade,
    required this.peso,
    required this.altura,
    required this.imc,
    required this.saude,
    required this.nivel,
    required this.objetivo,
    required this.progresso,
    required this.notificacoes,
    required this.mostrarNotificacoes,
    required this.aoEditar,
    required this.aoMudarSenha,
    required this.aoAlterarNotificacoes,
    required this.aoSair,
  });

  final String nome, email, idade, peso, altura, imc, nivel, objetivo;
  final Set<String> saude;
  final ProgressoTreino progresso;
  final bool notificacoes, mostrarNotificacoes;
  final VoidCallback aoEditar, aoMudarSenha, aoSair;
  final ValueChanged<bool>? aoAlterarNotificacoes;

  @override
  Widget build(BuildContext context) => ListView(
        children: [
          cabecalho('Meu perfil', 'Suas informações pessoais e físicas.'),
          const CircleAvatar(
            radius: 36,
            backgroundColor: roxo,
            foregroundColor: Colors.white,
            child: Icon(Icons.person_outline, size: 38),
          ),
          const SizedBox(height: 12),
          Text(nome,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge),
          Text(email, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: aoEditar,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Editar perfil'),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                _dado('Idade', idade, ' anos'),
                _dado('Altura', altura.replaceAll('.', ','), ' cm'),
                _dado('Peso', peso.replaceAll('.', ','), ' kg'),
                _dado('IMC', imc.replaceAll('.', ',')),
                _dado('Condições de saúde', saude.join(', ')),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                _dado('Objetivo selecionado', objetivo),
                _dado('Nível de experiência', nivel),
                _dado('Treinos concluídos', '${progresso.concluidos}'),
                _dado('Tempo ativo registrado',
                    formatarTempoTreino(progresso.segundos)),
                _dado(
                    'Calorias estimadas',
                    progresso.calorias == null
                        ? ''
                        : '${formatarCaloriasTreino(progresso.calorias)} kcal'),
              ],
            ),
          ),
          OutlinedButton.icon(
            onPressed: aoMudarSenha,
            icon: const Icon(Icons.lock_outline),
            label: const Text('Mudar senha'),
          ),
          if (mostrarNotificacoes)
            SwitchListTile(
              title: const Text('Lembrete de treino'),
              subtitle: const Text('Após as 19h, se você ainda não treinou.'),
              value: notificacoes,
              onChanged: aoAlterarNotificacoes,
            ),
          botaoPrincipal('Sair', aoSair),
        ],
      );

  Widget _dado(String titulo, String valor, [String unidade = '']) => ListTile(
      title: Text(titulo),
      subtitle: Text(valor.isEmpty ? 'Não informado' : '$valor$unidade'));
}
