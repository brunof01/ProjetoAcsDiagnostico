// Dados de exemplo apenas: endereços, MACs e nomes de rede são inventados (faixas privadas ou de documentação); 8.8.8.8 e 1.1.1.1 são os alvos reais do ping.

import 'dart:convert';
import 'dart:io';

import 'package:acsmobile/contrato/resultado.dart';
import 'package:acsmobile/testes/aparelho.dart';
import 'package:acsmobile/testes/conexao.dart';
import 'package:acsmobile/testes/dns.dart';
import 'package:acsmobile/testes/ip_publico.dart';
import 'package:acsmobile/testes/latencia.dart';
import 'package:acsmobile/testes/traceroute.dart';
import 'package:acsmobile/testes/velocidade.dart';
import 'package:acsmobile/platform/varredura_wifi_service.dart';
import 'package:acsmobile/platform/wifi_detalhes_service.dart';
import 'package:acsmobile/testes/wifi_atual.dart';
import 'package:acsmobile/testes/wifi_vizinhas.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _ler(String caminho) =>
    jsonDecode(File('../../contracts/$caminho').readAsStringSync()) as Map<String, Object?>;

Map<String, Object?> _exemplo(String nome) => _ler('examples/validos/$nome.json');

DateTime _data(Map<String, Object?> json, String campo) => DateTime.parse(json[campo]! as String);

Map<String, Object> _dados(Map<String, Object?> exemplo) => Map<String, Object>.from(exemplo['dados']! as Map);

void _confere(ResultadoTeste resultado, Map<String, Object?> exemplo) {
  final json = jsonDecode(jsonEncode(resultado.paraJson())) as Map<String, Object?>;
  for (final campo in ['iniciado_em', 'concluido_em']) {
    expect(json[campo], endsWith('Z'));
    expect(_data(json, campo), _data(exemplo, campo));
  }
  bool semDatas(String campo, Object? _) => campo == 'iniciado_em' || campo == 'concluido_em';
  expect({...json}..removeWhere(semDatas), {...exemplo}..removeWhere(semDatas));
}

final class _VarreduraFixa implements VarreduraWifiService {
  const _VarreduraFixa(this.falha);

  final FalhaVarredura falha;

  @override
  Future<Varredura> varrer() async => (redes: const <RedeVista>[], falha: falha);
}

void main() {
  test('tipos e status do app são os mesmos do schema', () {
    final propriedades = _ler('schemas/resultado.v1.schema.json')['properties']! as Map;
    expect(TipoTeste.values.map((tipo) => tipo.codigo), (propriedades['tipo'] as Map)['enum']);
    expect(StatusTeste.values.map((status) => status.codigo), (propriedades['status'] as Map)['enum']);
    expect(ResultadoTeste.versaoContrato, (propriedades['schema_versao'] as Map)['const']);
  });

  test('aparelho completo gera o JSON do exemplo aparelho-ok', () {
    final exemplo = _exemplo('aparelho-ok');
    final resultado = resultadoDoAparelho(
      _dados(exemplo),
      _data(exemplo, 'iniciado_em'),
      _data(exemplo, 'concluido_em'),
    );
    _confere(resultado, exemplo);
  });

  test('aparelho sem a versão do app sai como parcial', () {
    final dados = _dados(_exemplo('aparelho-ok'))..remove('versao_app');
    final resultado = resultadoDoAparelho(dados, DateTime.now(), DateTime.now());
    expect(resultado.status, StatusTeste.parcial);
    expect(resultado.paraJson()['dados'], dados);
  });

  test('aparelho sem nenhum dado sai como erro, sem o campo dados', () {
    final json = resultadoDoAparelho({}, DateTime.now(), DateTime.now()).paraJson();
    expect(json['status'], 'erro');
    expect(json['erro'], {'codigo': 'leitura_falhou'});
    expect(json.containsKey('dados'), isFalse);
  });

  test('conexão Wi-Fi sem VPN gera o JSON do exemplo conexao-ok', () {
    final exemplo = _exemplo('conexao-ok');
    final resultado = resultadoDaConexao(
      [ConnectivityResult.wifi],
      _data(exemplo, 'iniciado_em'),
      _data(exemplo, 'concluido_em'),
    );
    _confere(resultado, exemplo);
  });

  test('consultas de DNS geram o JSON do exemplo dns-ok', () {
    final exemplo = _exemplo('dns-ok');
    final consultas = [
      for (final consulta in _dados(exemplo)['consultas']! as List)
        (
          dominio: (consulta as Map)['dominio'] as String,
          tempoMs: (consulta['tempo_ms'] as num?)?.toDouble(),
        ),
    ];
    final resultado = resultadoDoDns(consultas, _data(exemplo, 'iniciado_em'), _data(exemplo, 'concluido_em'));
    _confere(resultado, exemplo);
  });

  test('trace da Cloudflare gera o JSON do exemplo ip_publico-ok', () {
    final exemplo = _exemplo('ip_publico-ok');
    final dados = _dados(exemplo);
    final trace = 'fl=1f1\nh=speed.cloudflare.com\nip=${dados['ip']}\ncolo=${dados['colo']}\nloc=${dados['pais']}\nwarp=off\n';
    final resultado = resultadoDoIpPublico(trace, _data(exemplo, 'iniciado_em'), _data(exemplo, 'concluido_em'));
    _confere(resultado, exemplo);
  });

  test('Wi-Fi sem permissão e sem dados nativos gera o JSON do exemplo wifi_atual-sem-permissao-e-sem-nativo', () {
    final exemplo = _exemplo('wifi_atual-sem-permissao-e-sem-nativo');
    final dados = _dados(exemplo);
    final rede = (ipLocal: dados['ip_local'] as String?, gateway: dados['gateway'] as String?, ssid: null, bssid: null);
    final resultado = resultadoDoWifi(
      rede,
      semDetalhes,
      false,
      _data(exemplo, 'iniciado_em'),
      _data(exemplo, 'concluido_em'),
    );
    _confere(resultado, exemplo);
  });

  test('Wi-Fi completo gera o JSON do exemplo wifi_atual-ok', () {
    final exemplo = _exemplo('wifi_atual-ok');
    final dados = _dados(exemplo);
    final rede = (
      ipLocal: dados['ip_local'] as String?,
      gateway: dados['gateway'] as String?,
      ssid: dados['ssid'] as String?,
      bssid: dados['bssid'] as String?,
    );
    final detalhes = (
      rssiDbm: dados['rssi_dbm'] as int?,
      frequenciaMhz: dados['frequencia_mhz'] as int?,
      linkMbps: dados['link_mbps'] as int?,
      suporta5ghz: dados['suporta_5ghz'] as bool?,
    );
    final resultado = resultadoDoWifi(rede, detalhes, true, _data(exemplo, 'iniciado_em'), _data(exemplo, 'concluido_em'));
    _confere(resultado, exemplo);
  });

  test('redes vizinhas geram o JSON do exemplo wifi_vizinhas-ok, sem a rede do cliente', () {
    final exemplo = _exemplo('wifi_vizinhas-ok');
    const vistas = <RedeVista>[
      (ssid: 'Vizinho_5G', bssid: '00:00:5e:00:53:04', frequenciaMhz: 5180, nivelDbm: -66),
      (ssid: 'Vizinho_B', bssid: '00:00:5e:00:53:02', frequenciaMhz: 2437, nivelDbm: -80),
      (ssid: 'Casa', bssid: '00:00:5e:00:53:ff', frequenciaMhz: 2437, nivelDbm: -40),
      (ssid: 'Vizinho_C', bssid: '00:00:5e:00:53:03', frequenciaMhz: 2462, nivelDbm: 0),
      (ssid: 'Vizinho_A', bssid: '00:00:5e:00:53:01', frequenciaMhz: 2437, nivelDbm: -71),
    ];
    const atual = (ipLocal: '192.168.0.23', gateway: '192.168.0.1', ssid: 'Casa', bssid: '00:00:5e:00:53:ff');
    final resultado = resultadoDasVizinhas(vistas, atual, _data(exemplo, 'iniciado_em'), _data(exemplo, 'concluido_em'));
    _confere(resultado, exemplo);
  });

  test('varredura que o aparelho não oferece segue o formato do exemplo wifi_vizinhas-nao_suportado', () async {
    final json = (await testarWifiVizinhas(varredura: const _VarreduraFixa(FalhaVarredura.naoSuportada))).paraJson();
    final exemplo = _exemplo('wifi_vizinhas-nao_suportado');
    bool semDatas(String campo, Object? _) => campo == 'iniciado_em' || campo == 'concluido_em';
    expect({...json}..removeWhere(semDatas), {...exemplo}..removeWhere(semDatas));
  });

  for (final nome in ['latencia-gateway-ok', 'latencia-internet-sem-resposta']) {
    test('latência gera o JSON do exemplo $nome', () {
      final exemplo = _exemplo(nome);
      final dados = _dados(exemplo);
      final rtt = dados['rtt_ms'] as Map?;
      final resultado = resultadoDaLatencia(
        AlvoLatencia.values.byName(dados['alvo']! as String),
        dados['host']! as String,
        dados['enviados']! as int,
        dados['recebidos']! as int,
        rtt == null
            ? null
            : (
                min: (rtt['min'] as num).toDouble(),
                media: (rtt['media'] as num).toDouble(),
                max: (rtt['max'] as num).toDouble(),
                jitter: (rtt['jitter'] as num?)?.toDouble(),
              ),
        _data(exemplo, 'iniciado_em'),
        _data(exemplo, 'concluido_em'),
      );
      _confere(resultado, exemplo);
    });
  }

  test('saltos do traceroute geram o JSON do exemplo traceroute-ok', () {
    final exemplo = _exemplo('traceroute-ok');
    final dados = _dados(exemplo);
    final saltos = [
      for (final salto in (dados['saltos']! as List).cast<Map<String, Object?>>())
        (salto: salto['salto']! as int, ip: salto['ip'] as String?, rttMs: (salto['rtt_ms'] as num?)?.toDouble()),
    ];
    final resultado = resultadoDoTraceroute(
      dados['destino']! as String,
      saltos,
      dados['chegou']! as bool,
      _data(exemplo, 'iniciado_em'),
      _data(exemplo, 'concluido_em'),
    );
    _confere(resultado, exemplo);
  });

  for (final nome in ['velocidade-ok', 'velocidade-parcial']) {
    test('medição de velocidade gera o JSON do exemplo $nome', () {
      final exemplo = _exemplo(nome);
      final dados = _dados(exemplo);
      double? numero(String campo) => (dados[campo] as num?)?.toDouble();
      final resultado = resultadoDaVelocidade(
        dados['servidor']! as String,
        (
          downloadMbps: numero('download_mbps'),
          uploadMbps: numero('upload_mbps'),
          latenciaMs: numero('latencia_ms'),
          jitterMs: numero('jitter_ms'),
          bytesBaixados: dados['bytes_baixados'] as int?,
          bytesEnviados: dados['bytes_enviados'] as int?,
          conexoes: dados['conexoes_paralelas'] as int?,
          servidorLimitou: false,
        ),
        dados['rede_movel_confirmada'] as bool?,
        _data(exemplo, 'iniciado_em'),
        _data(exemplo, 'concluido_em'),
      );
      _confere(resultado, exemplo);
    });
  }

  test('parcial com erro gera o JSON do exemplo velocidade-parcial', () {
    final exemplo = _exemplo('velocidade-parcial');
    final resultado = ResultadoTeste(
      tipo: TipoTeste.velocidade,
      status: StatusTeste.parcial,
      iniciadoEm: _data(exemplo, 'iniciado_em'),
      concluidoEm: _data(exemplo, 'concluido_em'),
      dados: _dados(exemplo),
      erro: const ErroTeste('upload_falhou'),
    );
    _confere(resultado, exemplo);
  });

  test('erro com mensagem gera o JSON do exemplo velocidade-erro', () {
    final exemplo = _exemplo('velocidade-erro');
    final resultado = ResultadoTeste(
      tipo: TipoTeste.velocidade,
      status: StatusTeste.erro,
      iniciadoEm: _data(exemplo, 'iniciado_em'),
      concluidoEm: _data(exemplo, 'concluido_em'),
      erro: const ErroTeste('timeout', 'speed.cloudflare.com não respondeu em 10 s'),
    );
    _confere(resultado, exemplo);
  });

  test('não suportado sem dados gera o JSON do exemplo wifi_vizinhas-nao_suportado', () {
    final exemplo = _exemplo('wifi_vizinhas-nao_suportado');
    final resultado = ResultadoTeste(
      tipo: TipoTeste.wifiVizinhas,
      status: StatusTeste.naoSuportado,
      iniciadoEm: _data(exemplo, 'iniciado_em'),
      concluidoEm: _data(exemplo, 'concluido_em'),
    );
    _confere(resultado, exemplo);
  });
}
