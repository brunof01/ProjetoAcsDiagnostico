// Dados de exemplo apenas: endereços, MACs e nomes de rede são inventados (faixas privadas ou de documentação); 8.8.8.8 e 1.1.1.1 são os alvos reais do ping.

import 'dart:io';

import 'package:acsmobile/contrato/resultado.dart';
import 'package:acsmobile/core/wifi.dart';
import 'package:acsmobile/platform/varredura_wifi_service.dart';
import 'package:acsmobile/platform/wifi_detalhes_service.dart';
import 'package:acsmobile/testes/conexao.dart';
import 'package:acsmobile/testes/dns.dart';
import 'package:acsmobile/testes/ip_publico.dart';
import 'package:acsmobile/testes/latencia.dart';
import 'package:acsmobile/testes/traceroute.dart';
import 'package:acsmobile/testes/wifi_atual.dart';
import 'package:acsmobile/testes/wifi_vizinhas.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dart_ping/dart_ping.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, Object?> _json(ResultadoTeste resultado) => resultado.paraJson();

Map<String, Object?> _conexao(List<ConnectivityResult> redes) =>
    _json(resultadoDaConexao(redes, DateTime.now(), DateTime.now()))['dados']! as Map<String, Object?>;

Future<Map<String, Object?>> _ipPublico(Future<http.Response> Function(http.Request) responder) async =>
    _json(await testarIpPublico(cliente: MockClient(responder)));

Map<String, Object?> _wifi(RedeWifi rede, {WifiDetalhes detalhes = semDetalhes, bool permitida = false}) =>
    _json(resultadoDoWifi(rede, detalhes, permitida, DateTime.now(), DateTime.now()));

final class _VarreduraFixa implements VarreduraWifiService {
  const _VarreduraFixa({this.redes = const [], this.falha});

  final List<RedeVista> redes;
  final FalhaVarredura? falha;

  @override
  Future<Varredura> varrer() async => (redes: redes, falha: falha);
}

Future<Map<String, Object?>> _vizinhas(_VarreduraFixa varredura, {RedeWifi? atual}) async => _json(
  await testarWifiVizinhas(
    varredura: varredura,
    lerRede: () async => atual ?? (ipLocal: null, gateway: null, ssid: null, bssid: null),
  ),
);

Future<Map<String, Object?>> _latencia(Stream<PingEvent> eventos) async =>
    _json(await testarLatencia(AlvoLatencia.internet, '1.1.1.1', pingar: (_) => eventos));

const _ms = Duration(microseconds: 1000);

Stream<PingEvent> _redeDeQuatroSaltos(String host, int alcance, {bool destinoResponde = true}) {
  final roteadores = {1: '192.168.0.1', 3: '203.0.113.1'};
  if (host != '8.8.8.8') {
    return Stream.value(PingResponse(ip: host, time: Duration(microseconds: host == '192.168.0.1' ? 2400 : 8100)));
  }
  if (roteadores[alcance] case final roteador?) {
    return Stream.value(PingError(ErrorType.timeToLiveExceeded, ip: roteador));
  }
  if (alcance >= 4 && destinoResponde) {
    return Stream.value(const PingResponse(ip: '8.8.8.8', time: Duration(microseconds: 12600)));
  }
  return Stream.value(PingSummary(transmitted: 1, received: 0));
}

Future<Map<String, Object?>> _traceroute(PingarComAlcance pingar) async => _json(await testarTraceroute(pingar: pingar));

void main() {
  test('conexão: tipo da rede e VPN', () {
    expect(_conexao([ConnectivityResult.mobile]), {'tipo_conexao': 'movel', 'vpn_ativa': false});
    expect(_conexao([ConnectivityResult.vpn, ConnectivityResult.wifi]), {'tipo_conexao': 'wifi', 'vpn_ativa': true});
    expect(_conexao([ConnectivityResult.none]), {'tipo_conexao': 'nenhuma', 'vpn_ativa': false});
    expect(_conexao([]), {'tipo_conexao': 'nenhuma', 'vpn_ativa': false});
    expect(_conexao([ConnectivityResult.bluetooth]), {'tipo_conexao': 'outra', 'vpn_ativa': false});
    expect(_conexao([ConnectivityResult.vpn]), {'tipo_conexao': 'outra', 'vpn_ativa': true});
  });

  test('dns: consulta que falha ou volta vazia sai sem tempo, e o teste continua ok', () async {
    final json = _json(
      await testarDns(
        resolver: (dominio) async => switch (dominio) {
          'google.com' => [InternetAddress('192.0.2.1')],
          'cloudflare.com' => throw const SocketException('sem rede'),
          _ => <InternetAddress>[],
        },
      ),
    );
    expect(json['status'], 'ok');
    final dados = json['dados']! as Map<String, Object?>;
    final consultas = (dados['consultas']! as List).cast<Map<String, Object>>();
    expect(consultas.map((consulta) => consulta['dominio']), ['google.com', 'cloudflare.com', 'gov.br']);
    expect(consultas.map((consulta) => consulta['sucesso']), [true, false, false]);
    expect(consultas.map((consulta) => consulta.containsKey('tempo_ms')), [true, false, false]);
    expect(dados['tempo_medio_ms'], consultas.first['tempo_ms']);
  });

  test('dns: nenhum nome resolvido sai como erro, sem dados', () async {
    final json = _json(await testarDns(resolver: (_) async => throw const SocketException('sem rede')));
    expect(json['status'], 'erro');
    expect(json['erro'], {'codigo': 'sem_resposta'});
    expect(json.containsKey('dados'), isFalse);
  });

  test('ip público: IPv6 e país desconhecido ficam de fora', () async {
    for (final pais in ['XX', 'T1']) {
      final json = await _ipPublico((_) async => http.Response('ip=2001:db8::1\ncolo=GRU\nloc=$pais\n', 200));
      expect(json['dados'], {'ip': '2001:db8::1', 'versao_ip': 6, 'fonte': 'cloudflare_trace', 'colo': 'GRU'});
    }
  });

  test('Wi-Fi: valores falsos do Android são descartados', () {
    expect(
      limparRedeWifi(ipLocal: '192.168.0.23', gateway: '192.168.0.1', ssid: '"Casa_5G"', bssid: '00:00:5E:00:53:01'),
      (ipLocal: '192.168.0.23', gateway: '192.168.0.1', ssid: 'Casa_5G', bssid: '00:00:5e:00:53:01'),
    );
    expect(
      limparRedeWifi(ipLocal: 'abc', gateway: '0.0.0.0', ssid: '<unknown ssid>', bssid: '02:00:00:00:00:00'),
      (ipLocal: null, gateway: null, ssid: null, bssid: null),
    );
    expect(limparRedeWifi(ssid: '""', bssid: '00:00:5e'), (ipLocal: null, gateway: null, ssid: null, bssid: null));
  });

  test('Wi-Fi: faixa e canal saem da frequência', () {
    expect(faixaECanal(2412), (faixa: '2.4', canal: 1));
    expect(faixaECanal(2484), (faixa: '2.4', canal: 14));
    expect(faixaECanal(5180), (faixa: '5', canal: 36));
    expect(faixaECanal(5825), (faixa: '5', canal: 165));
    expect(faixaECanal(5955), (faixa: '6', canal: 1));
    expect(faixaECanal(7115), (faixa: '6', canal: 233));
    expect(faixaECanal(3000), isNull);
  });

  test('Wi-Fi: frequência fora do contrato não vai, nem faixa e canal', () {
    final json = _wifi(
      (ipLocal: '192.168.0.23', gateway: '192.168.0.1', ssid: null, bssid: null),
      detalhes: (rssiDbm: -60, frequenciaMhz: 9000, linkMbps: 144, suporta5ghz: false),
    );
    expect(json['dados'], {
      'ip_local': '192.168.0.23',
      'gateway': '192.168.0.1',
      'permissao_localizacao': 'negada',
      'rssi_dbm': -60,
      'link_mbps': 144,
      'suporta_5ghz': false,
    });
  });

  test('redes vizinhas: cada falha da varredura vira o seu código', () async {
    final casos = {
      FalhaVarredura.semPermissao: 'sem_permissao',
      FalhaVarredura.localizacaoDesligada: 'localizacao_desligada',
      FalhaVarredura.falhou: 'varredura_falhou',
    };
    for (final MapEntry(key: falha, value: codigo) in casos.entries) {
      final json = await _vizinhas(_VarreduraFixa(falha: falha));
      expect(json['status'], 'erro');
      expect(json['erro'], {'codigo': codigo});
    }
  });

  test('redes vizinhas: a rede do cliente sai, inclusive repetidor com o mesmo nome', () async {
    final json = await _vizinhas(
      const _VarreduraFixa(
        redes: [
          (ssid: 'Casa', bssid: '00:00:5E:00:53:FF', frequenciaMhz: 2437, nivelDbm: -40),
          (ssid: 'Casa', bssid: '00:00:5e:00:53:fe', frequenciaMhz: 5180, nivelDbm: -55),
          (ssid: '', bssid: '00:00:5e:00:53:01', frequenciaMhz: 2412, nivelDbm: -127),
          (ssid: 'Vizinho', bssid: '00:00:5e:00:53:02', frequenciaMhz: 3000, nivelDbm: -70),
        ],
      ),
      atual: (ipLocal: '192.168.0.23', gateway: '192.168.0.1', ssid: 'Casa', bssid: '00:00:5e:00:53:ff'),
    );
    expect(json['status'], 'ok');
    expect(json['dados'], {
      'redes': [
        {'canal': 1, 'faixa': '2.4'},
      ],
    });

    final semVizinhos = await _vizinhas(const _VarreduraFixa());
    expect(semVizinhos['status'], 'ok');
    expect(semVizinhos['dados'], {'redes': <Object>[]});
  });

  test('Wi-Fi: status pelo IP local e pelo gateway', () {
    final soIp = _wifi((ipLocal: '192.168.0.23', gateway: null, ssid: null, bssid: null));
    expect(soIp['status'], 'parcial');
    expect(soIp['dados'], {'ip_local': '192.168.0.23', 'permissao_localizacao': 'negada'});

    final semWifi = _wifi((ipLocal: null, gateway: null, ssid: null, bssid: null));
    expect(semWifi['status'], 'erro');
    expect(semWifi['erro'], {'codigo': 'sem_wifi'});

    final completo = _wifi(
      (ipLocal: '192.168.0.23', gateway: '192.168.0.1', ssid: 'Casa_5G', bssid: '00:00:5e:00:53:01'),
      permitida: true,
    );
    expect(completo['status'], 'ok');
    expect((completo['dados']! as Map)['permissao_localizacao'], 'concedida');
    expect((completo['dados']! as Map)['ssid'], 'Casa_5G');
  });

  test('latência: perda e tempos vêm do resumo do ping', () async {
    final estatisticas = RoundTripStats.fromSamples([_ms * 2.1, _ms * 4.0, _ms * 3.0]);
    final json = await _latencia(
      Stream.fromIterable([
        const PingResponse(seq: 1, time: Duration(microseconds: 2100)),
        PingSummary(transmitted: 10, received: 9, stats: estatisticas),
      ]),
    );
    expect(json['status'], 'ok');
    final dados = json['dados']! as Map<String, Object?>;
    expect(dados['enviados'], 10);
    expect(dados['recebidos'], 9);
    expect(dados['perda_pct'], 10.0);
    final jitter = umaCasa(estatisticas.jitter!.inMicroseconds / 1000);
    expect(dados['rtt_ms'], {'min': 2.1, 'media': 3.0, 'max': 4.0, 'jitter': jitter});
  });

  test('latência: nenhum pacote de volta é 100% de perda, sem tempos', () async {
    final json = await _latencia(Stream.value(PingSummary(transmitted: 10, received: 0)));
    expect(json['status'], 'ok');
    final dados = json['dados']! as Map<String, Object?>;
    expect(dados['perda_pct'], 100.0);
    expect(dados.containsKey('rtt_ms'), isFalse);
  });

  test('latência: ping que não roda ou sem gateway saem como erro', () async {
    final semResumo = await _latencia(const Stream.empty());
    expect(semResumo['erro'], {'codigo': 'ping_falhou'});

    final falhaNoProcesso = await _latencia(Stream.error(const ProcessException('ping', [])));
    expect(falhaNoProcesso['erro'], {'codigo': 'ping_falhou'});

    final semGateway = _json(
      await testarLatenciaDoRoteador(
        lerRede: () async => (ipLocal: null, gateway: null, ssid: null, bssid: null),
        pingar: (_) => throw StateError('não deveria pingar'),
      ),
    );
    expect(semGateway['erro'], {'codigo': 'sem_gateway'});
  });

  test('traceroute: descobre os roteadores até o destino e mede cada um', () async {
    final json = await _traceroute(_redeDeQuatroSaltos);
    expect(json['status'], 'ok');
    expect(json['dados'], {
      'destino': '8.8.8.8',
      'chegou': true,
      'saltos': [
        {'salto': 1, 'ip': '192.168.0.1', 'rtt_ms': 2.4},
        {'salto': 2},
        {'salto': 3, 'ip': '203.0.113.1', 'rtt_ms': 8.1},
        {'salto': 4, 'ip': '8.8.8.8', 'rtt_ms': 12.6},
      ],
    });
  });

  test('traceroute: sem chegar ao destino, os saltos mudos do fim saem', () async {
    final json = await _traceroute(
      (host, alcance) => alcance == 1 || host != '8.8.8.8'
          ? _redeDeQuatroSaltos(host, alcance, destinoResponde: false)
          : Stream.value(PingSummary(transmitted: 1, received: 0)),
    );
    expect(json['status'], 'ok');
    expect(json['dados'], {
      'destino': '8.8.8.8',
      'chegou': false,
      'saltos': [
        {'salto': 1, 'ip': '192.168.0.1', 'rtt_ms': 2.4},
      ],
    });
  });

  test('traceroute: ninguém respondendo ou ping que não roda saem como erro', () async {
    final mudo = await _traceroute((_, _) => Stream.value(PingSummary(transmitted: 1, received: 0)));
    expect(mudo['erro'], {'codigo': 'sem_resposta'});

    final semPing = await _traceroute((_, _) => Stream.error(const ProcessException('ping', [])));
    expect(semPing['erro'], {'codigo': 'ping_falhou'});
  });

  test('ip público: resposta ruim ou sem rede saem como erro', () async {
    final casos = <(String, Future<http.Response> Function(http.Request))>[
      ('resposta_invalida', (_) async => http.Response('', 503)),
      ('resposta_invalida', (_) async => http.Response('colo=GRU\nloc=BR\n', 200)),
      ('sem_resposta', (_) async => throw const SocketException('sem rede')),
    ];
    for (final (codigo, responder) in casos) {
      final json = await _ipPublico(responder);
      expect(json['status'], 'erro');
      expect(json['erro'], {'codigo': codigo});
    }
  });
}
