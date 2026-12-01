import 'package:flutter/material.dart';
import '../componentes/componentes_avaliacao.dart';
import '../componentes/componentes_treino.dart';

class TelaEditarPerfil extends StatefulWidget {
  const TelaEditarPerfil({
    super.key,
    required this.dados,
    required this.condicoes,
    required this.aoSalvar,
  });

  final Map<String, String> dados;
  final Set<String> condicoes;
  final ValueChanged<Map<String, Object?>> aoSalvar;

  @override
  State<TelaEditarPerfil> createState() => _TelaEditarPerfilState();
}

class _TelaEditarPerfilState extends State<TelaEditarPerfil> {
  final _formulario = GlobalKey<FormState>();
  final _campos = <String, String>{};
  late final _condicoes = {...widget.condicoes};
  final _senha = TextEditingController();

  static const _objetivos = [
    'Perder Peso',
    'Ganhar Massa',
    'Melhorar Saúde',
    'Ganhar Flexibilidade',
    'Ganhar Resistência',
    'Outro',
  ];
  static const _niveis = ['Iniciante', 'Intermediário', 'Avançado'];
  static const _opcoesSaude = [
    'Nenhuma',
    'Problemas cardíacos',
    'Diabetes',
    'Pressão alta',
    'Problemas articulares',
    'Problemas respiratórios',
    'Gravidez',
    'Lesão recente',
  ];

  @override
  void dispose() {
    _senha.dispose();
    super.dispose();
  }

  Widget _campo(String chave, String rotulo, String? Function(String) validar,
      {TextInputType? teclado}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        initialValue: widget.dados[chave],
        decoration: InputDecoration(labelText: rotulo),
        keyboardType: teclado,
        validator: (valor) => validar(valor?.trim() ?? ''),
        onSaved: (valor) => _campos[chave] = valor!.trim(),
      ),
    );
  }

  Widget _opcao(String chave, String rotulo, List<String> opcoes) {
    return DropdownButtonFormField<String>(
      initialValue: widget.dados[chave],
      decoration: InputDecoration(labelText: rotulo),
      isExpanded: true,
      items: [
        for (final opcao in opcoes)
          DropdownMenuItem(value: opcao, child: Text(opcao)),
      ],
      onChanged: (_) {},
      onSaved: (opcao) => _campos[chave] = opcao!,
    );
  }

  void _salvar() {
    final formulario = _formulario.currentState!;
    if (!formulario.validate()) return;
    formulario.save();
    widget.aoSalvar({
      'nome': _campos['nome'],
      'novo_email': _campos['email'],
      'senha': _senha.text,
      'idade': int.parse(_campos['idade']!),
      'altura': interpretarNumeroPositivo(_campos['altura']!),
      'peso': interpretarNumeroPositivo(_campos['peso']!),
      'nivel': _campos['nivel'],
      'objetivo': _campos['objetivo'],
      'condicoes_saude': _condicoes.toList(),
    });
    _senha.clear();
  }

  @override
  Widget build(BuildContext context) {
    const decimal = TextInputType.numberWithOptions(decimal: true);
    return Form(
      key: _formulario,
      child: ListView(
        children: [
          cabecalho('Editar perfil',
              'Atualize seus dados e confirme com a senha atual.'),
          _campo(
              'nome',
              'Nome completo',
              (valor) => valor.isEmpty || valor.runes.length > 120
                  ? 'Informe seu nome.'
                  : null),
          _campo(
              'email',
              'E-mail',
              (valor) => valor.length > 190 ||
                      !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(valor)
                  ? 'Informe um e-mail válido.'
                  : null,
              teclado: TextInputType.emailAddress),
          _campo('idade', 'Idade (anos)', (valor) {
            final anos = int.tryParse(valor);
            return anos == null || anos < 1 || anos > 120
                ? 'Informe uma idade entre 1 e 120.'
                : null;
          }, teclado: TextInputType.number),
          _campo('altura', 'Altura (cm)', (valor) {
            final altura = interpretarNumeroPositivo(valor);
            return altura == null || altura < 30 || altura > 300
                ? 'Informe uma altura entre 30 e 300 cm.'
                : null;
          }, teclado: decimal),
          _campo('peso', 'Peso (kg)', (valor) {
            final peso = interpretarNumeroPositivo(valor);
            return peso == null || peso < 1 || peso > 999.99
                ? 'Informe um peso entre 1 e 999,99 kg.'
                : null;
          }, teclado: decimal),
          _opcao('objetivo', 'Objetivo', _objetivos),
          const SizedBox(height: 12),
          _opcao('nivel', 'Nível de experiência', _niveis),
          const SizedBox(height: 20),
          FormField<Set<String>>(
            initialValue: _condicoes,
            validator: (valor) => valor == null || valor.isEmpty
                ? 'Selecione uma condição ou marque Nenhuma.'
                : null,
            builder: (campo) => InputDecorator(
              decoration: InputDecoration(
                labelText: 'Condições de saúde',
                errorText: campo.errorText,
              ),
              child: Wrap(
                spacing: 8,
                children: [
                  for (final condicao in _opcoesSaude)
                    FilterChip(
                      label: Text(condicao),
                      selected: _condicoes.contains(condicao),
                      onSelected: (ativo) {
                        if (ativo) {
                          if (condicao == 'Nenhuma') _condicoes.clear();
                          _condicoes.remove('Nenhuma');
                          _condicoes.add(condicao);
                        } else {
                          _condicoes.remove(condicao);
                        }
                        campo.didChange({..._condicoes});
                      },
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _senha,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Senha atual'),
            validator: (valor) => valor == null || valor.isEmpty
                ? 'Confirme sua senha atual.'
                : null,
          ),
          const SizedBox(height: 20),
          botaoPrincipal('Salvar alterações', _salvar),
        ],
      ),
    );
  }
}
