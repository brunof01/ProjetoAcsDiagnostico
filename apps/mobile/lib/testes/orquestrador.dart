// Roda os testes na ordem que o banco mandou, envia cada resultado assim que ele termina e encerra o diagnóstico no fim.

import 'dart:async';

import '../contrato/resultado.dart';
import 'aparelho.dart';
import 'conexao.dart';
import 'dns.dart';
import 'ip_publico.dart';
import 'latencia.dart';
import 'traceroute.dart';
import 'velocidade.dart';
import 'wifi_atual.dart';
import 'wifi_vizinhas.dart';

typedef Teste = ({TipoTeste tipo, String rotulo, Future<ResultadoTeste> Function() executar});

enum EstadoTeste { aguardando, executando, concluido, falhou }

const _disponiveis = <String, List<Teste>>{
  'aparelho': [(tipo: TipoTeste.aparelho, rotulo: 'Informações do celular', executar: testarAparelho)],
  'conexao': [(tipo: TipoTeste.conexao, rotulo: 'Tipo de conexão', executar: testarConexao)],
  'wifi_atual': [(tipo: TipoTeste.wifiAtual, rotulo: 'Rede Wi-Fi', executar: testarWifiAtual)],
  'wifi_vizinhas': [(tipo: TipoTeste.wifiVizinhas, rotulo: 'Redes Wi-Fi ao redor', executar: testarWifiVizinhas)],
  'latencia': [
    (tipo: TipoTeste.latencia, rotulo: 'Resposta do roteador', executar: testarLatenciaDoRoteador),
    (tipo: TipoTeste.latencia, rotulo: 'Resposta da internet (Google)', executar: testarLatenciaDoGoogle),
    (tipo: TipoTeste.latencia, rotulo: 'Resposta da internet (Cloudflare)', executar: testarLatenciaDaCloudflare),
  ],
  'traceroute': [(tipo: TipoTeste.traceroute, rotulo: 'Caminho até a internet', executar: testarTraceroute)],
  'dns': [(tipo: TipoTeste.dns, rotulo: 'Servidor de nomes (DNS)', executar: testarDns)],
  'ip_publico': [(tipo: TipoTeste.ipPublico, rotulo: 'IP público', executar: testarIpPublico)],
};

const _limitePorTeste = Duration(seconds: 60);

List<Teste> testesDaSessao(List<String> tipos, {UsoDadosMoveis dadosMoveis = UsoDadosMoveis.semRedeMovel}) => [
  for (final tipo in tipos)
    if (tipo == TipoTeste.velocidade.codigo)
      (
        tipo: TipoTeste.velocidade,
        rotulo: 'Velocidade da internet',
        executar: () => testarVelocidade(uso: dadosMoveis),
      )
    else
      ...?_disponiveis[tipo],
];

bool precisaConfirmarDadosMoveis(List<String> tipos) => tipos.contains(TipoTeste.velocidade.codigo);

bool precisaDeLocalizacao(List<String> tipos) =>
    tipos.contains(TipoTeste.wifiAtual.codigo) || tipos.contains(TipoTeste.wifiVizinhas.codigo);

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
