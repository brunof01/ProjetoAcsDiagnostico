// Teste latencia: ping ICMP até o roteador e até a internet, com perda e variação (contracts/schemas/dados/latencia.v1.schema.json).

import 'dart:async';

import 'package:dart_ping/dart_ping.dart';

import '../contrato/resultado.dart';
import '../core/plataforma.dart';
import '../core/wifi.dart';

enum AlvoLatencia {
  gateway('gateway'),
  internet('internet');

  const AlvoLatencia(this.codigo);
  final String codigo;
}

typedef TemposRtt = ({double min, double media, double max, double? jitter});
typedef Pingar = Stream<PingEvent> Function(String host);

const _pings = 10;
const _limite = Duration(seconds: 20);

Future<ResultadoTeste> testarLatenciaDoRoteador({
  Future<RedeWifi> Function() lerRede = lerRedeWifi,
  Pingar pingar = _pingar,
}) async {
  final iniciadoEm = DateTime.now();
  if (!_suportado) return _naoSuportado(iniciadoEm);
  final gateway = (await lerRede()).gateway;
  if (gateway == null) return ResultadoTeste.falha(TipoTeste.latencia, iniciadoEm, 'sem_gateway');
  return testarLatencia(AlvoLatencia.gateway, gateway, pingar: pingar);
}

Future<ResultadoTeste> testarLatenciaDoGoogle() => testarLatencia(AlvoLatencia.internet, '8.8.8.8');

Future<ResultadoTeste> testarLatenciaDaCloudflare() => testarLatencia(AlvoLatencia.internet, '1.1.1.1');

Future<ResultadoTeste> testarLatencia(AlvoLatencia alvo, String host, {Pingar pingar = _pingar}) async {
  final iniciadoEm = DateTime.now();
  if (!_suportado) return _naoSuportado(iniciadoEm);
  try {
    final eventos = await pingar(host).timeout(_limite).toList();
    final resumo = eventos.whereType<PingSummary>().lastOrNull;
    if (resumo == null || resumo.transmitted == 0) {
      return ResultadoTeste.falha(TipoTeste.latencia, iniciadoEm, 'ping_falhou');
    }
    return resultadoDaLatencia(
      alvo,
      host,
      resumo.transmitted,
      resumo.received,
      _tempos(resumo.stats),
      iniciadoEm,
      DateTime.now(),
    );
  } on TimeoutException {
    return ResultadoTeste.falha(TipoTeste.latencia, iniciadoEm, 'tempo_esgotado');
  } on Exception {
    return ResultadoTeste.falha(TipoTeste.latencia, iniciadoEm, 'ping_falhou');
  }
}

ResultadoTeste resultadoDaLatencia(
  AlvoLatencia alvo,
  String host,
  int enviados,
  int recebidos,
  TemposRtt? rtt,
  DateTime iniciadoEm,
  DateTime concluidoEm,
) {
  final voltaram = recebidos.clamp(0, enviados);
  return ResultadoTeste(
    tipo: TipoTeste.latencia,
    status: StatusTeste.ok,
    iniciadoEm: iniciadoEm,
    concluidoEm: concluidoEm,
    dados: {
      'alvo': alvo.codigo,
      'host': host,
      'metodo': 'icmp',
      'enviados': enviados,
      'recebidos': voltaram,
      'perda_pct': umaCasa((enviados - voltaram) / enviados * 100),
      if (voltaram > 0 && rtt != null)
        'rtt_ms': {'min': rtt.min, 'media': rtt.media, 'max': rtt.max, 'jitter': ?rtt.jitter},
    },
  );
}

bool get _suportado => Plataforma.ehAndroid || Plataforma.ehIos;

ResultadoTeste _naoSuportado(DateTime iniciadoEm) => ResultadoTeste(
  tipo: TipoTeste.latencia,
  status: StatusTeste.naoSuportado,
  iniciadoEm: iniciadoEm,
  concluidoEm: DateTime.now(),
);

Stream<PingEvent> _pingar(String host) => Ping(host, count: _pings, interval: 1, timeout: 2).stream;

TemposRtt? _tempos(RoundTripStats? estatisticas) {
  final (min, media, max) = (estatisticas?.min, estatisticas?.avg, estatisticas?.max);
  if (min == null || media == null || max == null) return null;
  final jitter = estatisticas?.jitter;
  return (min: _ms(min), media: _ms(media), max: _ms(max), jitter: jitter == null ? null : _ms(jitter));
}

double _ms(Duration tempo) => umaCasa(tempo.inMicroseconds / 1000);
