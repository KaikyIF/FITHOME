import 'package:fithome/api_conta.dart';
import 'package:fithome/dados/progresso_treino.dart';
import 'package:fithome/main.dart';
import 'package:fithome/telas/tela_cronometro.dart';
import 'package:fithome/telas/tela_treino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const conta = <String, dynamic>{
  'id': 7,
  'nome': 'Pessoa Teste',
  'email': 'teste@example.com',
  'nivel': 'Iniciante',
  'objetivo': 'Perder Peso',
  'condicoes_saude': ['Nenhuma'],
  'idade': 26,
  'altura': 175.0,
  'peso': 70.0,
  'imc': 22.86,
};

Future<void> entrar(
  WidgetTester tester, {
  RequisicaoConta? requisicao,
  Map<String, Object> preferencias = const {},
}) async {
  tester.view.physicalSize = const Size(430, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues(preferencias);
  await tester.pumpWidget(FitHome(
    requisicaoConta: requisicao ?? (_, __) async => conta,
  ));
  final campos = find.byType(EditableText);
  await tester.enterText(campos.at(0), 'teste@example.com');
  await tester.enterText(campos.at(1), 'senha');
  await tocar(tester, find.text('Entrar'));
}

Future<void> tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.pumpAndSettle();
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('cards abrem seus exercícios e voltam ao início', (tester) async {
    await entrar(tester);
    const primeiros = {
      'Cardio': 'Burpee',
      'Força': 'Flexão de Braço',
      'Yoga': 'Alongamento Posterior da Coxa',
      'HIIT': 'Burpee',
    };
    for (final item in primeiros.entries) {
      await tocar(tester, find.text(item.key).first);
      expect(find.byType(TelaTreino), findsOneWidget);
      expect(find.text(item.value), findsOneWidget);
      await tocar(tester, find.byTooltip('Voltar'));
      expect(find.text('Categorias'), findsOneWidget);
    }
    await tocar(tester, find.text('Treino intervalado'));
    expect(find.byType(TelaTreino), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Categorias'), findsOneWidget);
  });

  testWidgets('voltar do detalhe preserva a busca da biblioteca',
      (tester) async {
    await entrar(tester);
    await tocar(tester, find.text('Exercícios'));
    await tester.enterText(find.byType(TextField), 'flexao');
    await tester.pumpAndSettle();
    await tocar(tester, find.text('Flexão de Braço'));
    expect(find.text('Como fazer'), findsOneWidget);
    await tocar(tester, find.text('Adicionar ao treino'));
    expect(find.text('Meu treino'), findsOneWidget);
    await tocar(tester, find.byTooltip('Voltar'));
    expect(find.text('Como fazer'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('flexao'), findsOneWidget);
    expect(find.text('1 exercício encontrado'), findsOneWidget);
    await tocar(tester, find.byTooltip('Voltar para o início'));
    expect(find.text('Categorias'), findsOneWidget);
  });

  testWidgets('execução pausa, avança e só registra o treino completo',
      (tester) async {
    await entrar(tester);
    await tocar(tester, find.text('Cardio'));
    await tocar(tester, find.text('Iniciar treino'));
    expect(find.text('Exercício 1 de 2'), findsOneWidget);
    await tocar(tester, find.text('Pausar'));
    expect(
        tester.widget<TelaCronometro>(find.byType(TelaCronometro)).emExecucao,
        isFalse);
    await tocar(tester, find.byTooltip('Reiniciar exercício'));
    await tocar(tester, find.byTooltip('Voltar'));
    expect(find.byType(TelaTreino), findsOneWidget);
    await tocar(tester, find.text('Iniciar treino'));
    await tocar(tester, find.text('Encerrar treino agora'));
    expect(find.text('Treino encerrado'), findsOneWidget);
    expect(find.text('0 de 2'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('progresso_7'), isNull);
    await tocar(tester, find.byTooltip('Voltar'));
    await tocar(tester, find.text('Cardio'));
    await tocar(tester, find.text('Iniciar treino'));
    await tocar(tester, find.text('Concluir exercício'));
    expect(find.text('Exercício 2 de 2'), findsOneWidget);
    await tocar(tester, find.text('Concluir exercício'));
    expect(find.text('Treino concluído!'), findsOneWidget);
    expect(find.text('2 de 2'), findsOneWidget);
    expect(lerProgresso(prefs.getString('progresso_7'), 0).concluidos, 1);
    await tocar(tester, find.text('Voltar ao início'));
    expect(find.text('Categorias'), findsOneWidget);
  });

  testWidgets('perfil solicita senha atual e mostra a resposta do servidor',
      (tester) async {
    await entrar(tester, requisicao: (acao, dados) async {
      if (acao == 'login') return conta;
      expect(acao, 'atualizar_perfil');
      expect(dados['email'], 'teste@example.com');
      expect(dados['novo_email'], 'outro@example.com');
      expect(dados['senha'], 'senha');
      expect(dados['peso'], 72.5);
      return {
        ...conta,
        'email': dados['novo_email'],
        'peso': 72.5,
        'imc': 23.67
      };
    });
    await tocar(tester, find.text('Perfil'));
    expect(find.text('22,86'), findsOneWidget);
    await tocar(tester, find.text('Editar perfil'));
    Finder campo(String rotulo) => find.byWidgetPredicate((widget) =>
        widget is TextField && widget.decoration?.labelText == rotulo);
    await tester.enterText(campo('E-mail'), 'outro@example.com');
    await tester.enterText(campo('Peso (kg)'), '72,5');
    tester.testTextInput.hide();
    await tester.scrollUntilVisible(
      campo('Senha atual'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(campo('Senha atual'), 'senha');
    await tocar(tester, find.text('Salvar alterações'));
    expect(find.text('outro@example.com'), findsOneWidget);
    expect(find.text('72,5 kg'), findsOneWidget);
    expect(find.text('23,67'), findsOneWidget);
  });

  testWidgets('registra tempo e calorias de sessão parcial sem perder legado',
      (tester) async {
    await entrar(tester, preferencias: {'completed_7': 3});
    await tocar(tester, find.text('Cardio'));
    await tocar(tester, find.text('Iniciar treino'));
    await tester.runAsync(() => Future<void>.delayed(
          const Duration(milliseconds: 1100),
        ));
    await tocar(tester, find.text('Pausar'));
    await tocar(tester, find.text('Encerrar treino agora'));
    final prefs = await SharedPreferences.getInstance();
    final progresso = lerProgresso(prefs.getString('progresso_7'), 0);
    expect(progresso.concluidos, 3);
    expect(progresso.segundos, greaterThanOrEqualTo(1));
    expect(progresso.calorias, greaterThan(0));
    await tocar(tester, find.text('Voltar ao início'));
    await tocar(tester, find.text('Progresso'));
    expect(find.text('Perder Peso'), findsOneWidget);
    expect(find.text('Calorias estimadas'), findsOneWidget);
  });
}
