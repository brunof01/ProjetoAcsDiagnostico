// Teste traceroute: os roteadores do caminho até a internet, descobertos com pings de alcance limitado (contracts/schemas/dados/traceroute.v1.schema.json).

import 'dart:async';

import 'package:dart_ping/dart_ping.dart';

import '../contrato/resultado.dart';
import '../core/plataforma.dart';

typedef PingarComAlcance = Stream<PingEvent> Function(String host, int alcance);
typedef Salto = ({int salto, String? ip, double? rttMs});

const _destino = '8.8.8.8';
const _maximoDeSaltos = 20;
const _alcanceDireto = 64;
const _limitePorFase = Duration(seconds: 10);

Future<ResultadoTeste> testarTraceroute({PingarComAlcance pingar = _pingar}) async {
  final iniciadoEm = DateTime.now();
  if (!Plataforma.ehAndroid && !Plataforma.ehIos) {
    return ResultadoTeste(
      tipo: TipoTeste.traceroute,
      status: StatusTeste.naoSuportado,
      iniciadoEm: iniciadoEm,
      concluidoEm: DateTime.now(),
    );
  }
  try {
    final respostas = await Future.wait([
      for (var alcance = 1; alcance <= _maximoDeSaltos; alcance++) _quemRespondeu(pingar(_destino, alcance)),
    ]).timeout(_limitePorFase);
    final ultimo = respostas.indexWhere((resposta) => resposta.chegou);
    final caminho = ultimo == -1 ? respostas : respostas.sublist(0, ultimo + 1);
    final roteadores = {for (final resposta in caminho) ?resposta.ip};
    final tempos = Map.fromEntries(
      await Future.wait([
        for (final ip in roteadores) _tempo(pingar(ip, _alcanceDireto)).then((tempo) => MapEntry(ip, tempo)),
      ]).timeout(_limitePorFase),
    );
    return resultadoDoTraceroute(
      _destino,
      [for (final (indice, resposta) in caminho.indexed) (salto: indice + 1, ip: resposta.ip, rttMs: tempos[resposta.ip])],
      ultimo != -1,
      iniciadoEm,
      DateTime.now(),
    );
  } on TimeoutException {
    return ResultadoTeste.falha(TipoTeste.traceroute, iniciadoEm, 'tempo_esgotado');
  } on Exception {
    return ResultadoTeste.falha(TipoTeste.traceroute, iniciadoEm, 'ping_falhou');
  }
}

ResultadoTeste resultadoDoTraceroute(
  String destino,
  List<Salto> saltos,
  bool chegou,
  DateTime iniciadoEm,
  DateTime concluidoEm,
) {
  final ultimoQueRespondeu = saltos.lastIndexWhere((salto) => salto.ip != null);
  if (ultimoQueRespondeu == -1) {
    return ResultadoTeste(
      tipo: TipoTeste.traceroute,
      status: StatusTeste.erro,
      iniciadoEm: iniciadoEm,
      concluidoEm: concluidoEm,
      erro: const ErroTeste('sem_resposta'),
    );
  }
  return ResultadoTeste(
    tipo: TipoTeste.traceroute,
    status: StatusTeste.ok,
    iniciadoEm: iniciadoEm,
    concluidoEm: concluidoEm,
    dados: {
      'destino': destino,
      'chegou': chegou,
      'saltos': [
        for (final salto in saltos.take(ultimoQueRespondeu + 1))
          {'salto': salto.salto, 'ip': ?salto.ip, 'rtt_ms': ?salto.rttMs},
      ],
    },
  );
}

Stream<PingEvent> _pingar(String host, int alcance) => Ping(host, count: 1, timeout: 2, ttl: alcance).stream;

Future<({String? ip, bool chegou})> _quemRespondeu(Stream<PingEvent> eventos) async {
  for (final evento in await eventos.toList()) {
    switch (evento) {
      case PingResponse(:final ip?):
        return (ip: ip, chegou: true);
      case PingError(error: ErrorType.timeToLiveExceeded, :final ip?):
        return (ip: ip, chegou: false);
      default:
        continue;
    }
  }
  return (ip: null, chegou: false);
}

Future<double?> _tempo(Stream<PingEvent> eventos) async {
  for (final evento in await eventos.toList()) {
    if (evento case PingResponse(:final time?)) return umaCasa(time.inMicroseconds / 1000);
  }
  return null;
}
