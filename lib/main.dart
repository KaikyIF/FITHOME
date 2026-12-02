import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_conta.dart';
import 'lembretes_treino.dart';
import 'dados/exercicios.dart';
import 'dados/progresso_treino.dart';

import 'telas/tela_detalhe_exercicio.dart';
import 'telas/tela_editar_perfil.dart';
import 'telas/tela_biblioteca_exercicios.dart';
import 'telas/tela_objetivo.dart';
import 'telas/tela_saude.dart';
import 'telas/tela_inicio.dart';
import 'telas/tela_nivel.dart';
import 'telas/tela_login.dart';
import 'telas/tela_medidas.dart';
import 'telas/tela_mudar_senha.dart';
import 'telas/tela_dados_pessoais.dart';
import 'telas/tela_perfil.dart';
import 'telas/tela_recuperar_senha.dart';
import 'telas/tela_cadastro.dart';
import 'telas/tela_treino_concluido.dart';
import 'telas/tela_treino.dart';
import 'telas/tela_cronometro.dart';
import 'componentes/componentes_avaliacao.dart';
import 'componentes/componentes_treino.dart';

// Inicializa o aplicativo no Flutter.
void main() => runApp(const FitHome());

/// Configura o tema e o cliente HTTP usado pelo app.
class FitHome extends StatelessWidget {
  const FitHome({super.key, this.requisicaoConta = requisitarConta});

  final RequisicaoConta requisicaoConta;
  @override
  Widget build(BuildContext contexto) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'FitHome',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: roxo),
          scaffoldBackgroundColor: const Color(0xFFF9F7FB),
        ),
        home: AplicativoFitHome(requisicaoConta: requisicaoConta),
      );
}

/// Hospeda a navegação e mantém o estado da sessão entre as telas.
class AplicativoFitHome extends StatefulWidget {
  const AplicativoFitHome({super.key, required this.requisicaoConta});

  final RequisicaoConta requisicaoConta;
  @override
  State<AplicativoFitHome> createState() => _EstadoAplicativoFitHome();
}

class _EstadoAplicativoFitHome extends State<AplicativoFitHome> {
  // Os controladores sobrevivem à troca de telas durante o cadastro.
  final nome = TextEditingController(),
      email = TextEditingController(),
      password = TextEditingController();
  final idade = TextEditingController(),
      peso = TextEditingController(),
      altura = TextEditingController();
  final confirmarSenha = TextEditingController();
  // Os dois campos notificam o cartão de IMC pelo mesmo Listenable.
  late final medidas = Listenable.merge([peso, altura]);
  // O conjunto mantém cada condição de saúde selecionada uma única vez.
  final saude = <String>{};
  bool mostrarSenha = false, aceitouTermos = false;
  // Controla o indicador de carregamento e impede o envio duplicado do formulário.
  bool enviandoConta = false;
  int? idUsuario;

  // A tela ativa e a aba selecionada são controladas separadamente.
  int pagina = 0, aba = 0;
  ProgressoTreino _progresso = progressoVazio;
  Future<void> _gravacaoProgresso = Future.value();
  String _imc = '';
  String nivel = 'Iniciante',
      objetivo = 'Perder Peso',
      selecionado = 'Força em Casa';
  final _lembretes = LembretesTreino();
  bool get _suportaLembretes =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool notificacoes = false;
  bool _configurandoLembrete = false;

  Future<bool> _usarLembretes(Future<bool> Function() operacao) async {
    if (!_suportaLembretes) return false;
    try {
      return await operacao();
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> _alterarLembrete(bool ativar) async {
    final id = idUsuario;
    if (id == null || _configurandoLembrete) return;
    setState(() => _configurandoLembrete = true);
    final ativo = await _usarLembretes(() => _lembretes.configurar(id, ativar));
    if (!mounted || idUsuario != id) return;
    setState(() {
      notificacoes = ativo;
      _configurandoLembrete = false;
    });
    if (ativar && !ativo) {
      _mostrarMensagem('Permita as notificações nas configurações do Android.');
    }
  }

  Timer? cronometro;
  final _tempoExercicio = Stopwatch();
  List<String> _exerciciosTreino = [];
  List<String> _sequencia = [];
  final _selecionadosTreino = <String>{};
  String _exercicioDetalhe = '';
  int _paginaOrigemTreino = 6;
  int _indiceExercicio = 0;
  Duration _tempoAtivo = Duration.zero;
  double? _pesoTreino;
  double _caloriasAtivas = 0;
  double? _caloriasResumo;
  int _segundosResumo = 0;
  int _exerciciosConcluidos = 0;
  final marcados = <String>{};

  static const _categoriasTreino = {
    'Cardio': CategoriaExercicio.cardio,
    'Força em Casa': CategoriaExercicio.forca,
    'Flexibilidade': CategoriaExercicio.flexibilidade,
    'HIIT': CategoriaExercicio.hiit,
  };

  int get _duracaoExercicio =>
      fichasExercicios[_sequencia[_indiceExercicio]]!.segundos;
  int get _segundosRestantes =>
      (_duracaoExercicio - _tempoExercicio.elapsed.inSeconds)
          .clamp(0, _duracaoExercicio);
  // Mantém contagem, tempo e calorias no mesmo registro local por conta.
  void _salvarProgresso() {
    final id = idUsuario;
    if (id == null) return;
    final registro = serializarProgresso(_progresso);
    _gravacaoProgresso = _gravacaoProgresso.then((_) async {
      try {
        final preferencias = await SharedPreferences.getInstance();
        if (await preferencias.setString('progresso_$id', registro)) return;
      } on Exception {
        // A próxima gravação inclui os totais mantidos na sessão.
      }
      if (mounted && idUsuario == id) {
        _mostrarMensagem(
            'Não foi possível salvar o progresso neste dispositivo.');
      }
    });
  }

  // Limpa os dados da sessão antes de voltar ao login.
  void sair() {
    unawaited(_usarLembretes(() async {
      await _lembretes.sair();
      return true;
    }));
    _pararCronometro();
    setState(() {
      idUsuario = null;
      pagina = 0;
      aba = 0;
      nivel = 'Iniciante';
      objetivo = 'Perder Peso';
      selecionado = 'Força em Casa';
      _progresso = progressoVazio;
      _imc = '';
      notificacoes = false;
      _configurandoLembrete = false;
      marcados.clear();
      _selecionadosTreino.clear();
      _exerciciosTreino = [];
      _sequencia = [];
      _tempoExercicio.reset();
      saude.clear();
      for (final campo in [
        nome,
        email,
        idade,
        peso,
        altura,
        password,
        confirmarSenha,
      ]) {
        campo.clear();
      }
      mostrarSenha = false;
      aceitouTermos = false;
    });
  }

  void _abrirTreino(String titulo, Iterable<String> exercicios) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _paginaOrigemTreino = pagina;
      selecionado = titulo;
      _exerciciosTreino = exercicios.toList();
      _selecionadosTreino
        ..clear()
        ..addAll(_exerciciosTreino);
      pagina = 8;
    });
  }

  void _iniciarTreino() {
    if (_selecionadosTreino.isEmpty) return;
    setState(() {
      _sequencia =
          _exerciciosTreino.where(_selecionadosTreino.contains).toList();
      _indiceExercicio = 0;
      _exerciciosConcluidos = 0;
      _tempoAtivo = Duration.zero;
      _caloriasAtivas = 0;
      _pesoTreino = interpretarNumeroPositivo(peso.text);
      _tempoExercicio.reset();
      pagina = 11;
    });
    _retomarCronometro();
  }

  void _retomarCronometro() {
    if (pagina != 11 || _tempoExercicio.isRunning) return;
    setState(_tempoExercicio.start);
    cronometro = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (_segundosRestantes == 0) {
        _concluirExercicio();
      } else {
        setState(() {});
      }
    });
  }

  void _pararCronometro() {
    cronometro?.cancel();
    cronometro = null;
    _tempoExercicio.stop();
  }

  void _concluirExercicio() {
    if (pagina != 11) return;
    _pararCronometro();
    setState(() {
      _registrarIntervalo();
      _exerciciosConcluidos++;
      _tempoExercicio.reset();
      if (_exerciciosConcluidos < _sequencia.length) _indiceExercicio++;
    });
    if (_exerciciosConcluidos == _sequencia.length) _concluirTreino();
  }

  void _registrarIntervalo() {
    final limite = Duration(seconds: _duracaoExercicio);
    final medido = _tempoExercicio.elapsed;
    final ativo = medido > limite ? limite : medido;
    _tempoAtivo += ativo;
    final pesoKg = _pesoTreino;
    if (pesoKg != null) {
      final ficha = fichasExercicios[_sequencia[_indiceExercicio]]!;
      final minutos = ativo.inMicroseconds / Duration.microsecondsPerMinute;
      _caloriasAtivas += ficha.met * 3.5 * pesoKg / 200 * minutos;
    }
  }

  // Libera o cronômetro e os controladores quando o app sai da árvore.
  @override
  void dispose() {
    cronometro?.cancel();
    for (final controlador in [
      nome,
      email,
      password,
      confirmarSenha,
      idade,
      peso,
      altura,
    ]) {
      controlador.dispose();
    }
    super.dispose();
  }

  // Fecha o teclado antes de trocar de etapa.
  void _irPara(int destino) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => pagina = destino);
  }

  // Mantém o aviso acima do botão para permitir nova tentativa.
  void _mostrarMensagem(String mensagem) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(mensagem),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 88),
      ));
  }

  // Só abre o app depois que a API confirmar e devolver a conta.
  Future<void> _enviarConta(String acao, Map<String, Object?> dados) async {
    // Ignora novos toques enquanto a requisição anterior estiver pendente.
    if (enviandoConta) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => enviandoConta = true);
    final editando = acao == 'atualizar_perfil';
    try {
      final conta = await widget.requisicaoConta(acao, dados);
      final id = conta['id'];
      final nomeConta = conta['nome'];
      final emailConta = conta['email'];
      final nivelConta = conta['nivel'];
      final objetivoConta = conta['objetivo'];
      final condicoes = conta['condicoes_saude'];
      final idadeConta = conta['idade'];
      final alturaConta = conta['altura'];
      final pesoConta = conta['peso'];
      final imcConta = conta['imc'];
      // Avaliações anteriores à migração podem ter idade ou medidas nulas.
      if (id is! int ||
          nomeConta is! String ||
          emailConta is! String ||
          nivelConta is! String ||
          objetivoConta is! String ||
          condicoes is! List ||
          (idadeConta != null && idadeConta is! int) ||
          (alturaConta != null && alturaConta is! num) ||
          (pesoConta != null && pesoConta is! num) ||
          (imcConta != null && imcConta is! num) ||
          (editando && id != idUsuario)) {
        throw const ErroApi('A API retornou um cadastro incompleto.');
      }
      var progressoConta = _progresso;
      if (!editando) {
        try {
          await _gravacaoProgresso;
          final preferencias = await SharedPreferences.getInstance();
          progressoConta = lerProgresso(
            preferencias.getString('progresso_$id'),
            preferencias.getInt('completed_$id') ?? 0,
          );
        } on Exception {
          progressoConta = progressoVazio;
        }
      }
      final lembreteAtivo = editando
          ? notificacoes
          : await _usarLembretes(() => _lembretes.ativarConta(id));
      // Uma resposta pode chegar depois que o widget já saiu da tela.
      if (!mounted) return;
      setState(() {
        idUsuario = id;
        notificacoes = lembreteAtivo;
        nome.text = nomeConta;
        email.text = emailConta;
        idade.text = idadeConta?.toString() ?? '';
        altura.text = alturaConta?.toString() ?? '';
        peso.text = pesoConta?.toString() ?? '';
        _imc = imcConta?.toStringAsFixed(2) ?? '';
        nivel = nivelConta;
        objetivo = objetivoConta;
        saude
          ..clear()
          ..addAll(condicoes.whereType<String>());
        // A sessão não precisa guardar a senha após a autenticação.
        password.clear();
        confirmarSenha.clear();
        mostrarSenha = false;
        aceitouTermos = false;
        _progresso = progressoConta;
        pagina = 6;
        if (!editando) aba = 0;
      });
      if (editando) _mostrarMensagem('Perfil atualizado.');
    } on ErroApi catch (erro) {
      if (mounted) _mostrarMensagem(erro.mensagem);
      // Desbloqueia o formulário também quando a API retorna um erro.
    } finally {
      if (mounted) setState(() => enviandoConta = false);
    }
  }

  // Reúne as respostas das etapas e envia o cadastro de uma só vez.
  void _cadastrar() {
    final anos = int.tryParse(idade.text.trim());
    final quilogramas = interpretarNumeroPositivo(peso.text);
    final centimetros = interpretarNumeroPositivo(altura.text);
    // Volta à etapa correspondente quando faltam dados obrigatórios.
    if (nome.text.trim().isEmpty || anos == null || anos < 1 || anos > 120) {
      _mostrarMensagem('Informe seu nome e uma idade entre 1 e 120 anos.');
      _irPara(3);
      return;
    }
    if (quilogramas == null ||
        quilogramas < 1 ||
        quilogramas > 999.99 ||
        centimetros == null ||
        centimetros < 30 ||
        centimetros > 300) {
      _mostrarMensagem('Confira o peso em kg e a altura em cm.');
      _irPara(4);
      return;
    }
    if (saude.isEmpty) {
      _mostrarMensagem('Selecione as condições de saúde ou marque Nenhuma.');
      _irPara(5);
      return;
    }
    // O servidor recebe as medidas e calcula o IMC que será gravado.
    _enviarConta('cadastro', {
      'nome': nome.text.trim(),
      'email': email.text.trim(),
      'senha': password.text,
      'idade': anos,
      'altura': centimetros,
      'peso': quilogramas,
      'nivel': nivel,
      'objetivo': objetivo,
      'condicoes_saude': saude.toList(),
    });
  }

  // Valida os dados de acesso antes de navegar ou chamar a API.
  void _enviarCredenciais({required bool cadastrando}) {
    if (cadastrando && nome.text.trim().isEmpty) {
      _mostrarMensagem('Informe seu nome.');
      return;
    }
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email.text.trim())) {
      _mostrarMensagem('Informe um e-mail válido.');
      return;
    }
    // O mínimo depende do fluxo. O bcrypt usa um limite de 72 bytes.
    final minimo = cadastrando ? 6 : 1;
    if (password.text.runes.length < minimo ||
        utf8.encode(password.text).length > 72) {
      _mostrarMensagem(
        'Confira a senha. No cadastro, use pelo menos 6 caracteres e até 72 bytes.',
      );
      return;
    }
    if (cadastrando &&
        (password.text != confirmarSenha.text || !aceitouTermos)) {
      _mostrarMensagem(
        password.text != confirmarSenha.text
            ? 'As senhas precisam ser iguais.'
            : 'Aceite os termos para criar a conta.',
      );
      return;
    }
    if (cadastrando) {
      _irPara(2);
    } else {
      _enviarConta('login', {
        'email': email.text.trim(),
        'senha': password.text,
      });
    }
  }

  // Mantém os dados do cadastro quando a pessoa avança ou volta entre etapas.
  Widget _telaAvaliacao() => switch (pagina) {
        0 => TelaLogin(
            email: email,
            password: password,
            mostrarSenha: mostrarSenha,
            aoAlternarSenha: _alternarVisibilidadeSenha,
            enviar: () => _enviarCredenciais(cadastrando: false),
            aoCadastrar: () => _irPara(1),
            aoEsquecerSenha: _abrirRecuperarSenha,
          ),
        1 => TelaCadastro(
            email: email,
            password: password,
            mostrarSenha: mostrarSenha,
            aoAlternarSenha: _alternarVisibilidadeSenha,
            enviar: () => _enviarCredenciais(cadastrando: true),
            nome: nome,
            confirmarSenha: confirmarSenha,
            aceitouTermos: aceitouTermos,
            aoAlterarAceite: (valor) =>
                setState(() => aceitouTermos = valor ?? false),
            aoVoltar: () => _irPara(0),
          ),
        2 => TelaNivel(
            nivel: nivel,
            aoSelecionar: (valor) => setState(() => nivel = valor),
            aoVoltar: () => _irPara(1),
            aoContinuar: () => _irPara(3),
          ),
        3 => TelaDadosPessoais(
            nome: nome,
            idade: idade,
            aoVoltar: () => _irPara(2),
            aoContinuar: () => _irPara(4),
          ),
        4 => TelaMedidas(
            peso: peso,
            altura: altura,
            medidas: medidas,
            idade: int.tryParse(idade.text.trim()),
            aoVoltar: () => _irPara(3),
            aoContinuar: () => _irPara(5),
          ),
        5 => TelaSaude(
            saude: saude,
            aoAlternar: _alternarCondicao,
            aoVoltar: () => _irPara(4),
            aoContinuar: () => _irPara(7),
          ),
        _ => TelaObjetivo(
            objetivo: objetivo,
            editandoObjetivo: false,
            aoSelecionar: (valor) => setState(() => objetivo = valor),
            aoVoltar: () => _irPara(5),
            aoContinuar: _cadastrar,
          ),
      };

  // A opção Nenhuma é exclusiva e pode ser desmarcada como as demais.
  void _alternarCondicao(String condicao) => setState(() {
        if (saude.remove(condicao)) return;
        if (condicao == 'Nenhuma') {
          saude.clear();
        } else {
          saude.remove('Nenhuma');
        }
        saude.add(condicao);
      });

  void _alternarVisibilidadeSenha() =>
      setState(() => mostrarSenha = !mostrarSenha);

  Future<void> _abrirRecuperarSenha() async {
    final recuperada = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => TelaRecuperarSenha(
          emailInicial: email.text.trim(),
          requisicao: widget.requisicaoConta,
        ),
      ),
    );
    if (!mounted || recuperada == null) return;
    email.text = recuperada;
    password.clear();
    _mostrarMensagem('Senha redefinida. Entre com sua nova senha.');
  }

  Future<void> _abrirMudarSenha() async {
    final alterada = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => TelaMudarSenha(
          email: email.text,
          requisicao: widget.requisicaoConta,
        ),
      ),
    );
    if (mounted && alterada == true) {
      _mostrarMensagem('Senha alterada com sucesso.');
    }
  }

  // Escolhe a aba exibida pela barra de navegação.
  Widget _telaAba() => switch (aba) {
        0 => TelaInicio(
            nome: nome.text,
            nivel: nivel,
            concluidos: _progresso.concluidos,
            segundosAtivos: _progresso.segundos,
            caloriasEstimadas: _progresso.calorias,
            totalAtividades: marcados.length,
            aoAbrirTreino: (valor) => _abrirTreino(
              valor,
              fichasExercicios.entries
                  .where((item) =>
                      item.value.categorias.contains(_categoriasTreino[valor]))
                  .map((item) => item.key),
            ),
          ),
        1 => TelaBibliotecaExercicios(
            exercicios: fichasExercicios.keys.toList(),
            aoVoltar: _voltarTreino,
            aoAbrirExercicio: (valor) {
              FocusManager.instance.primaryFocus?.unfocus();
              setState(() {
                _exercicioDetalhe = valor;
                pagina = 9;
              });
            },
          ),
        _ => TelaPerfil(
            nome: nome.text,
            email: email.text,
            idade: idade.text,
            peso: peso.text,
            altura: altura.text,
            imc: _imc,
            saude: saude,
            nivel: nivel,
            objetivo: objetivo,
            progresso: _progresso,
            notificacoes: notificacoes,
            mostrarNotificacoes: _suportaLembretes,
            aoEditar: () => _irPara(12),
            aoMudarSenha: _abrirMudarSenha,
            aoAlterarNotificacoes:
                _configurandoLembrete ? null : _alterarLembrete,
            aoSair: sair,
          ),
      };

  // As telas abertas a partir de uma aba compartilham a barra superior.
  Widget _telaTreino() => switch (pagina) {
        8 => TelaTreino(
            selecionado: selecionado,
            nivel: nivel,
            exercicios: _exerciciosTreino,
            marcados: _selecionadosTreino,
            aoAlternar: (exercicio, marcado) => setState(() => marcado
                ? _selecionadosTreino.add(exercicio)
                : _selecionadosTreino.remove(exercicio)),
            aoIniciar: _iniciarTreino,
          ),
        9 => TelaDetalheExercicio(
            selecionado: _exercicioDetalhe,
            aoAdicionar: () {
              marcados.add(_exercicioDetalhe);
              _abrirTreino('Meu treino', marcados);
            },
          ),
        10 => TelaTreinoConcluido(
            treino: selecionado,
            segundosAtivos: _segundosResumo,
            caloriasEstimadas: _caloriasResumo,
            exerciciosConcluidos: _exerciciosConcluidos,
            totalExercicios: _sequencia.length,
            aoVoltarInicio: () => setState(() {
              pagina = 6;
              aba = 0;
            }),
          ),
        11 => TelaCronometro(
            treino: selecionado,
            exercicio: _sequencia[_indiceExercicio],
            posicao: _indiceExercicio + 1,
            total: _sequencia.length,
            segundos: _segundosRestantes,
            duracaoExercicio: _duracaoExercicio,
            emExecucao: _tempoExercicio.isRunning,
            aoAlternar: _tempoExercicio.isRunning
                ? () => setState(_pararCronometro)
                : _retomarCronometro,
            aoReiniciar: () => setState(() {
              _registrarIntervalo();
              _tempoExercicio.reset();
            }),
            aoConcluirExercicio: _concluirExercicio,
            aoConcluir: _concluirTreino,
          ),
        12 => Stack(
            fit: StackFit.expand,
            children: [
              AbsorbPointer(
                absorbing: enviandoConta,
                child: TelaEditarPerfil(
                  dados: {
                    'nome': nome.text,
                    'email': email.text,
                    'idade': idade.text,
                    'peso': peso.text,
                    'altura': altura.text,
                    'nivel': nivel,
                    'objetivo': objetivo,
                  },
                  condicoes: saude,
                  aoSalvar: (dados) => _enviarConta('atualizar_perfil', {
                    ...dados,
                    'email': email.text,
                  }),
                ),
              ),
              if (enviandoConta)
                const Align(
                  alignment: Alignment.topCenter,
                  child: LinearProgressIndicator(),
                ),
            ],
          ),
        _ => _telaAba(),
      };

  void _concluirTreino() {
    if (pagina != 11) return;
    _pararCronometro();
    final completo = _exerciciosConcluidos == _sequencia.length;
    setState(() {
      if (!completo) _registrarIntervalo();
      _segundosResumo = _tempoAtivo.inSeconds;
      _caloriasResumo =
          _pesoTreino != null && _segundosResumo > 0 ? _caloriasAtivas : null;
      _progresso = (
        concluidos: _progresso.concluidos + (completo ? 1 : 0),
        segundos: _progresso.segundos + _segundosResumo,
        calorias: _caloriasResumo == null
            ? _progresso.calorias
            : (_progresso.calorias ?? 0) + _caloriasResumo!,
      );
      pagina = 10;
    });
    final id = idUsuario;
    if (completo && id != null) {
      unawaited(_usarLembretes(() async {
        await _lembretes.registrarTreino(id);
        return true;
      }));
    }
    if (completo || _segundosResumo > 0) _salvarProgresso();
  }

  void _voltarTreino() {
    if (enviandoConta) return;
    FocusManager.instance.primaryFocus?.unfocus();
    _pararCronometro();
    setState(() {
      if (pagina == 6) {
        aba = 0;
      } else {
        pagina = switch (pagina) {
          11 => 8,
          8 => _paginaOrigemTreino,
          _ => 6,
        };
      }
    });
  }

  @override
  Widget build(BuildContext contexto) {
    // A tela de objetivo pertence à avaliação mesmo com o identificador 7. O 6 abre as abas.
    final emAvaliacao = pagina <= 5 || pagina == 7;
    if (emAvaliacao) {
      // Bloqueia o formulário enquanto o servidor processa a solicitação.
      return Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            AbsorbPointer(absorbing: enviandoConta, child: _telaAvaliacao()),
            if (enviandoConta)
              const SafeArea(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: LinearProgressIndicator(),
                ),
              ),
          ],
        ),
      );
    }
    final naBiblioteca = pagina == 6 && aba == 1;
    final podeVoltarAoInicio = pagina != 6 || aba != 0;
    return PopScope<Object?>(
      canPop: !podeVoltarAoInicio,
      onPopInvokedWithResult: (saiu, _) {
        if (!saiu && podeVoltarAoInicio) _voltarTreino();
      },
      child: Scaffold(
        appBar: naBiblioteca
            ? null
            : AppBar(
                title: const Text(
                  'FitHome',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                foregroundColor: roxo,
                leading: pagina != 6
                    ? IconButton(
                        tooltip: 'Voltar',
                        icon: const Icon(Icons.arrow_back),
                        onPressed: _voltarTreino,
                      )
                    : null,
              ),
        body: SafeArea(
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (aba == 1)
                Offstage(
                  offstage: !naBiblioteca,
                  child: ExcludeFocus(
                    excluding: !naBiblioteca,
                    child: _telaAba(),
                  ),
                ),
              if (!naBiblioteca)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: _telaTreino(),
                ),
            ],
          ),
        ),
        bottomNavigationBar: (pagina == 6)
            ? NavigationBar(
                selectedIndex: aba,
                onDestinationSelected: (v) => setState(() => aba = v),
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    label: 'Início',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.fitness_center),
                    label: 'Exercícios',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.person_outline),
                    label: 'Perfil',
                  ),
                ],
              )
            : null,
      ),
    );
  }
}
