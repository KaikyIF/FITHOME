import 'dart:convert';

import 'package:flutter/material.dart';

import '../api_conta.dart';

class TelaMudarSenha extends StatefulWidget {
  const TelaMudarSenha(
      {super.key, required this.email, required this.requisicao});

  final String email;
  final RequisicaoConta requisicao;

  @override
  State<TelaMudarSenha> createState() => _TelaMudarSenhaState();
}

class _TelaMudarSenhaState extends State<TelaMudarSenha> {
  final _formulario = GlobalKey<FormState>();
  final _atual = TextEditingController();
  final _nova = TextEditingController();
  final _confirmacao = TextEditingController();
  bool _salvando = false;
  bool _mostrarSenhas = false;
  String? _erro;

  @override
  void dispose() {
    _atual.dispose();
    _nova.dispose();
    _confirmacao.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (_salvando || !_formulario.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      await widget.requisicao('alterar_senha', {
        'email': widget.email,
        'senha': _atual.text,
        'nova_senha': _nova.text,
      });
      if (mounted) Navigator.of(context).pop(true);
    } on ErroApi catch (erro) {
      if (mounted) {
        setState(() {
          _erro = erro.mensagem;
          _salvando = false;
        });
      }
    }
  }

  Widget _campo(
    String rotulo,
    TextEditingController controller,
    String? Function(String) validar,
    String autofillHint,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        enabled: !_salvando,
        obscureText: !_mostrarSenhas,
        autocorrect: false,
        enableSuggestions: false,
        autofillHints: [autofillHint],
        decoration: InputDecoration(labelText: rotulo),
        validator: (valor) => validar(valor ?? ''),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_salvando,
        child: Scaffold(
          appBar: AppBar(title: const Text('Mudar senha')),
          body: SafeArea(
            child: AutofillGroup(
              onDisposeAction: AutofillContextAction.cancel,
              child: Form(
                key: _formulario,
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    _campo(
                      'Senha atual',
                      _atual,
                      (valor) => valor.isEmpty ||
                              utf8.encode(valor).length > 72 ||
                              valor.contains('\u0000')
                          ? 'Informe uma senha atual válida.'
                          : null,
                      AutofillHints.password,
                    ),
                    _campo(
                      'Nova senha',
                      _nova,
                      (valor) {
                        if (valor.runes.length < 6 ||
                            utf8.encode(valor).length > 72 ||
                            valor.contains('\u0000')) {
                          return 'Use pelo menos 6 caracteres e até 72 bytes.';
                        }
                        return valor == _atual.text
                            ? 'Escolha uma senha diferente da atual.'
                            : null;
                      },
                      AutofillHints.newPassword,
                    ),
                    _campo(
                      'Confirmar nova senha',
                      _confirmacao,
                      (valor) => valor.isEmpty || valor != _nova.text
                          ? 'As senhas precisam ser iguais.'
                          : null,
                      AutofillHints.newPassword,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Mostrar senhas'),
                      value: _mostrarSenhas,
                      onChanged: _salvando
                          ? null
                          : (valor) => setState(() => _mostrarSenhas = valor),
                    ),
                    if (_erro != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            _erro!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      ),
                    FilledButton(
                      onPressed: _salvando ? null : _salvar,
                      child: Text(_salvando ? 'Salvando…' : 'Salvar senha'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
