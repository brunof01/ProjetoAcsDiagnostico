import 'dart:async';

import 'package:acsmobile/contrato/resultado.dart';
import 'package:acsmobile/core/conta.dart';
import 'package:acsmobile/testes/orquestrador.dart';
import 'package:flutter_test/flutter_test.dart';

ResultadoTeste _resultado(TipoTeste tipo, StatusTeste status) => ResultadoTeste(
  tipo: tipo,
  status: status,
  iniciadoEm: DateTime.now(),
  concluidoEm: DateTime.now(),
  dados: status == StatusTeste.ok ? const {'campo': 1} : null,
  erro: status == StatusTeste.erro ? const ErroTeste('falhou') : null,
);

void main() {
  test('roda na ordem, envia cada resultado antes do próximo teste e finaliza no fim', () async {
    final eventos = <String>[];
    final estados = <(int, EstadoTeste)>[];
    Teste teste(TipoTeste tipo, StatusTeste status) => (
      tipo: tipo,
      rotulo: tipo.codigo,
      executar: () async {
        eventos.add('executa ${tipo.codigo}');
        return _resultado(tipo, status);
      },
    );

    await executarTestes(
      [teste(TipoTeste.aparelho, StatusTeste.ok), teste(TipoTeste.conexao, StatusTeste.erro)],
      enviar: (resultado) async => eventos.add('envia ${resultado.tipo.codigo} ${resultado.status.codigo}'),
      finalizar: () async => eventos.add('finaliza'),
      aoMudar: (indice, estado) => estados.add((indice, estado)),
    );

    expect(eventos, ['executa aparelho', 'envia aparelho ok', 'executa conexao', 'envia conexao erro', 'finaliza']);
    expect(estados, [
      (0, EstadoTeste.executando),
      (0, EstadoTeste.concluido),
      (1, EstadoTeste.executando),
      (1, EstadoTeste.falhou),
    ]);
  });

  test('teste que quebra ou não termina vira erro e o diagnóstico continua', () async {
    final enviados = <ResultadoTeste>[];
    var finalizou = false;

    await executarTestes(
      [
        (tipo: TipoTeste.aparelho, rotulo: 'quebra', executar: () async => throw StateError('falha')),
        (tipo: TipoTeste.conexao, rotulo: 'não termina', executar: () => Completer<ResultadoTeste>().future),
      ],
      enviar: (resultado) async => enviados.add(resultado),
      finalizar: () async => finalizou = true,
      aoMudar: (_, _) {},
      limitePorTeste: const Duration(milliseconds: 20),
    );

    expect(enviados.map((resultado) => (resultado.tipo, resultado.status, resultado.erro?.codigo)), [
      (TipoTeste.aparelho, StatusTeste.erro, 'falha_inesperada'),
      (TipoTeste.conexao, StatusTeste.erro, 'tempo_esgotado'),
    ]);
    expect(finalizou, isTrue);
  });

  test('resultado recusado pelo banco é trocado por um erro e o diagnóstico segue', () async {
    final enviados = <ResultadoTeste>[];
    final estados = <EstadoTeste>[];
    var finalizou = false;

    await executarTestes(
      [(tipo: TipoTeste.aparelho, rotulo: 'aparelho', executar: () async => _resultado(TipoTeste.aparelho, StatusTeste.ok))],
      enviar: (resultado) async {
        enviados.add(resultado);
        if (resultado.status == StatusTeste.ok) throw const ResultadoRecusado();
      },
      finalizar: () async => finalizou = true,
      aoMudar: (_, estado) => estados.add(estado),
    );

    expect(enviados.last.status, StatusTeste.erro);
    expect(enviados.last.erro?.codigo, 'resultado_recusado');
    expect(estados.last, EstadoTeste.falhou);
    expect(finalizou, isTrue);
  });

  test('atendimento encerrado para tudo, sem rodar o resto nem finalizar', () async {
    final executados = <TipoTeste>[];
    var finalizou = false;
    Teste teste(TipoTeste tipo) => (
      tipo: tipo,
      rotulo: tipo.codigo,
      executar: () async {
        executados.add(tipo);
        return _resultado(tipo, StatusTeste.ok);
      },
    );

    await expectLater(
      executarTestes(
        [teste(TipoTeste.aparelho), teste(TipoTeste.conexao)],
        enviar: (_) async => throw const FalhaConta('encerrado'),
        finalizar: () async => finalizou = true,
        aoMudar: (_, _) {},
      ),
      throwsA(isA<FalhaConta>()),
    );
    expect(executados, [TipoTeste.aparelho]);
    expect(finalizou, isFalse);
  });

  test('segue a lista do banco e pula os testes que o app ainda não roda', () {
    final testes = testesDaSessao(['conexao', 'aparelho', 'velocidade', 'desconhecido']);
    expect(testes.map((teste) => teste.tipo), [TipoTeste.aparelho]);
    expect(testes.single.rotulo, 'Informações do celular');
  });
}
