// Roda os testes na ordem que o banco mandou, envia cada resultado assim que ele termina e encerra o diagnóstico no fim.

import 'dart:async';

import '../contrato/resultado.dart';
import 'aparelho.dart';

typedef Teste = ({TipoTeste tipo, String rotulo, Future<ResultadoTeste> Function() executar});

enum EstadoTeste { aguardando, executando, concluido, falhou }

const _disponiveis = <String, List<Teste>>{
  'aparelho': [(tipo: TipoTeste.aparelho, rotulo: 'Informações do celular', executar: testarAparelho)],
};

const _limitePorTeste = Duration(seconds: 60);

List<Teste> testesDaSessao(List<String> tipos) => [for (final tipo in tipos) ...?_disponiveis[tipo]];

Future<void> executarTestes(
  List<Teste> testes, {
  required Future<void> Function(ResultadoTeste resultado) enviar,
  required Future<void> Function() finalizar,
  required void Function(int indice, EstadoTeste estado) aoMudar,
  Duration limitePorTeste = _limitePorTeste,
}) async {
  for (final (indice, teste) in testes.indexed) {
    aoMudar(indice, EstadoTeste.executando);
    var resultado = await _executar(teste, limitePorTeste);
    try {
      await enviar(resultado);
    } on ResultadoRecusado {
      resultado = ResultadoTeste.falha(teste.tipo, resultado.iniciadoEm, 'resultado_recusado');
      await enviar(resultado);
    }
    aoMudar(indice, resultado.status == StatusTeste.erro ? EstadoTeste.falhou : EstadoTeste.concluido);
  }
  await finalizar();
}

Future<ResultadoTeste> _executar(Teste teste, Duration limite) async {
  final iniciadoEm = DateTime.now();
  try {
    return await teste.executar().timeout(limite);
  } on TimeoutException {
    return ResultadoTeste.falha(teste.tipo, iniciadoEm, 'tempo_esgotado');
  } catch (_) {
    return ResultadoTeste.falha(teste.tipo, iniciadoEm, 'falha_inesperada');
  }
}
