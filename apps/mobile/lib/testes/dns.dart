// Teste dns: quanto o DNS do celular, normalmente o do provedor, demora para resolver nomes conhecidos (contracts/schemas/dados/dns.v1.schema.json).

import 'dart:io';

import '../contrato/resultado.dart';

typedef ConsultaDns = ({String dominio, double? tempoMs});

const _dominios = ['google.com', 'cloudflare.com', 'gov.br'];
const _limitePorConsulta = Duration(seconds: 5);

Future<ResultadoTeste> testarDns({Future<List<InternetAddress>> Function(String dominio) resolver = InternetAddress.lookup}) async {
  final iniciadoEm = DateTime.now();
  final consultas = [for (final dominio in _dominios) await _consultar(dominio, resolver)];
  return resultadoDoDns(consultas, iniciadoEm, DateTime.now());
}

Future<ConsultaDns> _consultar(String dominio, Future<List<InternetAddress>> Function(String) resolver) async {
  final cronometro = Stopwatch()..start();
  try {
    final enderecos = await resolver(dominio).timeout(_limitePorConsulta);
    final tempoMs = cronometro.elapsedMicroseconds / 1000;
    return (dominio: dominio, tempoMs: enderecos.isEmpty ? null : tempoMs);
  } on Exception {
    return (dominio: dominio, tempoMs: null);
  }
}

ResultadoTeste resultadoDoDns(List<ConsultaDns> consultas, DateTime iniciadoEm, DateTime concluidoEm) {
  final tempos = [for (final consulta in consultas) ?consulta.tempoMs];
  if (tempos.isEmpty) {
    return ResultadoTeste(
      tipo: TipoTeste.dns,
      status: StatusTeste.erro,
      iniciadoEm: iniciadoEm,
      concluidoEm: concluidoEm,
      erro: const ErroTeste('sem_resposta'),
    );
  }
  return ResultadoTeste(
    tipo: TipoTeste.dns,
    status: StatusTeste.ok,
    iniciadoEm: iniciadoEm,
    concluidoEm: concluidoEm,
    dados: {
      'consultas': [
        for (final consulta in consultas)
          {
            'dominio': consulta.dominio,
            'sucesso': consulta.tempoMs != null,
            if (consulta.tempoMs case final tempo?) 'tempo_ms': umaCasa(tempo),
          },
      ],
      'tempo_medio_ms': umaCasa(tempos.reduce((a, b) => a + b) / tempos.length),
    },
  );
}
