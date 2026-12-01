// Teste ip_publico: IP de saída para a internet, lido no trace da Cloudflare (contracts/schemas/dados/ip_publico.v1.schema.json).

import 'dart:io';

import 'package:http/http.dart' as http;

import '../contrato/resultado.dart';

final _trace = Uri.https('speed.cloudflare.com', '/cdn-cgi/trace');
const _limite = Duration(seconds: 10);
final _pais = RegExp(r'^[A-Z]{2}$');

Future<ResultadoTeste> testarIpPublico({http.Client? cliente}) async {
  final iniciadoEm = DateTime.now();
  final conexao = cliente ?? http.Client();
  try {
    final resposta = await conexao.get(_trace).timeout(_limite);
    if (resposta.statusCode != 200) return ResultadoTeste.falha(TipoTeste.ipPublico, iniciadoEm, 'resposta_invalida');
    return resultadoDoIpPublico(resposta.body, iniciadoEm, DateTime.now());
  } on Exception {
    return ResultadoTeste.falha(TipoTeste.ipPublico, iniciadoEm, 'sem_resposta');
  } finally {
    if (cliente == null) conexao.close();
  }
}

ResultadoTeste resultadoDoIpPublico(String trace, DateTime iniciadoEm, DateTime concluidoEm) {
  final campos = {
    for (final linha in trace.split('\n'))
      if (linha.indexOf('=') case final posicao when posicao > 0)
        linha.substring(0, posicao).trim(): linha.substring(posicao + 1).trim(),
  };
  final ip = InternetAddress.tryParse(campos['ip'] ?? '');
  if (ip == null) {
    return ResultadoTeste(
      tipo: TipoTeste.ipPublico,
      status: StatusTeste.erro,
      iniciadoEm: iniciadoEm,
      concluidoEm: concluidoEm,
      erro: const ErroTeste('resposta_invalida'),
    );
  }
  final colo = campos['colo'];
  final pais = campos['loc'];
  return ResultadoTeste(
    tipo: TipoTeste.ipPublico,
    status: StatusTeste.ok,
    iniciadoEm: iniciadoEm,
    concluidoEm: concluidoEm,
    dados: {
      'ip': ip.address,
      'versao_ip': ip.type == InternetAddressType.IPv6 ? 6 : 4,
      'fonte': 'cloudflare_trace',
      if (colo != null && colo.isNotEmpty) 'colo': colo,
      if (pais != null && _pais.hasMatch(pais) && pais != 'XX') 'pais': pais,
    },
  );
}
