import 'dart:convert';
import 'dart:io';

import 'package:acsmobile/contrato/resultado.dart';
import 'package:acsmobile/testes/aparelho.dart';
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
