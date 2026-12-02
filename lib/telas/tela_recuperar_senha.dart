import 'dart:convert';

import 'package:flutter/material.dart';

import '../api_conta.dart';

class TelaRecuperarSenha extends StatefulWidget {
  const TelaRecuperarSenha({
    super.key,
    required this.emailInicial,
    required this.requisicao,
  });

  final String emailInicial;
  final RequisicaoConta requisicao;

  @override
  State<TelaRecuperarSenha> createState() => _TelaRecuperarSenhaState();
}

class _TelaRecuperarSenhaState extends State<TelaRecuperarSenha> {
  final _formulario = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.emailInicial);
  final _codigo = TextEditingController();
  final _senha = TextEditingController();
  final _confirmacao = TextEditingController();
  bool _solicitado = false;
  bool _ocupado = false;
  String? _erro;

  @override
  void dispose() {
    _email.dispose();
    _codigo.dispose();
    _senha.dispose();
    _confirmacao.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (_ocupado || !_formulario.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _ocupado = true;
      _erro = null;
    });
    try {
      await widget.requisicao(
        _solicitado ? 'redefinir_senha' : 'solicitar_recuperacao',
        {
          'email': _email.text.trim(),
          if (_solicitado) ...{
            'codigo': _codigo.text.trim(),
            'nova_senha': _senha.text,
          },
        },
      );
      if (!mounted) return;
      if (_solicitado) {
        Navigator.of(context).pop(_email.text.trim());
      } else {
        setState(() => _solicitado = true);
      }
    } on ErroApi catch (erro) {
      if (mounted) setState(() => _erro = erro.mensagem);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Widget _campo(
    String rotulo,
    TextEditingController controller,
    String? Function(String) validar, {
    bool senha = false,
    TextInputType? teclado,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: TextFormField(
          controller: controller,
          enabled: !_ocupado,
          obscureText: senha,
          autocorrect: false,
          enableSuggestions: false,
          keyboardType: teclado,
          decoration: InputDecoration(labelText: rotulo),
          validator: (valor) => validar(valor ?? ''),
        ),
      );

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_ocupado,
        child: Scaffold(
          appBar: AppBar(title: const Text('Recuperar senha')),
          body: SafeArea(
            child: Form(
              key: _formulario,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(_solicitado
                      ? 'Se houver uma conta para ${_email.text.trim()}, você receberá um código válido por 15 minutos.'
                      : 'Informe o e-mail da sua conta para receber um código de recuperação.'),
                  const SizedBox(height: 20),
                  if (!_solicitado)
                    _campo('E-mail', _email, (valor) {
                      final email = valor.trim();
                      return email.length <= 190 &&
                              RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                  .hasMatch(email)
                          ? null
                          : 'Informe um e-mail válido.';
                    }, teclado: TextInputType.emailAddress)
                  else ...[
                    _campo(
                      'Código de recuperação',
                      _codigo,
                      (valor) => RegExp(r'^[a-fA-F0-9]{32}$')
                              .hasMatch(valor.trim())
                          ? null
                          : 'Cole o código de 32 caracteres enviado por e-mail.',
                    ),
                    _campo('Nova senha', _senha, (valor) {
                      return valor.runes.length >= 6 &&
                              utf8.encode(valor).length <= 72 &&
                              !valor.contains('\u0000')
                          ? null
                          : 'Use pelo menos 6 caracteres e até 72 bytes.';
                    }, senha: true),
                    _campo(
                      'Confirmar nova senha',
                      _confirmacao,
                      (valor) => valor.isNotEmpty && valor == _senha.text
                          ? null
                          : 'As senhas precisam ser iguais.',
                      senha: true,
                    ),
                  ],
                  if (_erro != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          _erro!,
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.error),
                        ),
                      ),
                    ),
                  FilledButton(
                    onPressed: _ocupado ? null : _enviar,
                    child: Text(_ocupado
                        ? 'Aguarde…'
                        : _solicitado
                            ? 'Redefinir senha'
                            : 'Enviar código'),
                  ),
                  if (_solicitado)
                    TextButton(
                      onPressed: _ocupado
                          ? null
                          : () => setState(() {
                                _codigo.clear();
                                _senha.clear();
                                _confirmacao.clear();
                                _erro = null;
                                _solicitado = false;
                              }),
                      child:
                          const Text('Solicitar outro código ou trocar e-mail'),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
}
