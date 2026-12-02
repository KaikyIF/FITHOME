import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class LembretesTreino {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _inicializacao;
  Future<void> _fila = Future.value();
  static const _dias = 30;
  static const _primeiroId = 1900;
  static const _detalhes = NotificationDetails(
    android: AndroidNotificationDetails(
      'lembretes_treino',
      'Lembretes de treino',
      channelDescription: 'Avisos para lembrar de treinar no FitHome.',
    ),
  );

  Future<void> _inicializar() async {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('America/Sao_Paulo'));
    await _plugin.initialize(const InitializationSettings(
      android: AndroidInitializationSettings('ic_lembrete_treino'),
    ));
  }

  Future<T> _executar<T>(Future<T> Function(SharedPreferences) tarefa) {
    final operacao = _fila.then((_) async {
      _inicializacao ??= _inicializar();
      await _inicializacao;
      return tarefa(await SharedPreferences.getInstance());
    });
    _fila = operacao.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return operacao;
  }

  Future<bool> ativarConta(int conta) => _executar((prefs) async {
        await _cancelar();
        if (prefs.getBool('lembrete_ativo_$conta') != true ||
            await _android?.areNotificationsEnabled() != true) {
          return false;
        }
        await _agendar(prefs, conta);
        return true;
      });

  Future<bool> configurar(int conta, bool ativo) => _executar((prefs) async {
        final permitido =
            ativo && await _android?.requestNotificationsPermission() == true;
        await _cancelar();
        if (permitido) await _agendar(prefs, conta);
        await prefs.setBool('lembrete_ativo_$conta', permitido);
        return permitido;
      });

  Future<void> sair() => _executar((_) => _cancelar());

  Future<void> registrarTreino(int conta) => _executar((prefs) async {
        final agora = tz.TZDateTime.now(tz.local);
        await prefs.setInt('lembrete_treino_$conta', _data(agora));
        final idHoje = _id(agora);
        await _plugin.cancel(idHoje);
        if (prefs.getBool('lembrete_ativo_$conta') == true &&
            await _android?.areNotificationsEnabled() == true) {
          await _agendar(prefs, conta);
        }
      });

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  int _data(tz.TZDateTime dia) => dia.year * 10000 + dia.month * 100 + dia.day;

  int _id(tz.TZDateTime dia) =>
      _primeiroId +
      DateTime.utc(dia.year, dia.month, dia.day)
              .difference(DateTime.utc(2000))
              .inDays %
          (_dias + 1);

  Future<void> _cancelar() async {
    for (var i = 0; i <= _dias; i++) {
      await _plugin.cancel(_primeiroId + i);
    }
  }

  Future<void> _agendar(SharedPreferences prefs, int conta) async {
    final agora = tz.TZDateTime.now(tz.local);
    final ultimoTreino = prefs.getInt('lembrete_treino_$conta');
    // Cada dia tem seu próprio aviso. Concluir um treino cancela só o aviso do dia.
    for (var i = 0; i < _dias; i++) {
      final horario = tz.TZDateTime(
        tz.local,
        agora.year,
        agora.month,
        agora.day + i,
        19,
      );
      if (!horario.isAfter(agora) || _data(horario) == ultimoTreino) continue;
      await _plugin.zonedSchedule(
        _id(horario),
        'Hora de treinar',
        'Você ainda não concluiu um treino hoje.',
        horario,
        _detalhes,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }
}
