import 'dart:convert';

typedef ProgressoTreino = ({int concluidos, int segundos, double? calorias});

const ProgressoTreino progressoVazio =
    (concluidos: 0, segundos: 0, calorias: null);

ProgressoTreino lerProgresso(String? registro, int legado) {
  if (registro != null) {
    try {
      final dados = jsonDecode(registro);
      if (dados is Map) {
        final concluidos = dados['concluidos'];
        final segundos = dados['segundos'];
        final calorias = dados['calorias'];
        if (concluidos is int &&
            concluidos >= 0 &&
            segundos is int &&
            segundos >= 0 &&
            (calorias == null ||
                calorias is num && calorias.isFinite && calorias >= 0)) {
          return (
            concluidos: concluidos,
            segundos: segundos,
            calorias: calorias?.toDouble()
          );
        }
      }
    } on FormatException {
      // Preserva a contagem antiga se o registro estiver ilegível.
    }
  }
  return (concluidos: legado, segundos: 0, calorias: null);
}

String serializarProgresso(ProgressoTreino progresso) => jsonEncode({
      'concluidos': progresso.concluidos,
      'segundos': progresso.segundos,
      'calorias': progresso.calorias,
    });

String formatarTempoTreino(int segundos) {
  final horas = segundos ~/ 3600;
  final minutos = (segundos ~/ 60) % 60;
  final resto = segundos % 60;
  if (horas > 0) return '$horas h $minutos min';
  if (minutos > 0) return '$minutos min $resto s';
  return '$resto s';
}

String formatarCaloriasTreino(double? calorias) {
  if (calorias == null) return '—';
  return calorias.round().toString();
}
