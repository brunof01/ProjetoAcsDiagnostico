// Resultado de um teste no formato do contrato (contracts/schemas/resultado.v1.schema.json).

enum TipoTeste {
  aparelho('aparelho'),
  conexao('conexao'),
  wifiAtual('wifi_atual'),
  wifiVizinhas('wifi_vizinhas'),
  latencia('latencia'),
  dns('dns'),
  ipPublico('ip_publico'),
  velocidade('velocidade'),
  traceroute('traceroute');

  const TipoTeste(this.codigo);

  final String codigo;
}

enum StatusTeste {
  ok('ok'),
  parcial('parcial'),
  erro('erro'),
  naoSuportado('nao_suportado');

  const StatusTeste(this.codigo);

  final String codigo;
}

class ErroTeste {
  const ErroTeste(this.codigo, [this.mensagem]);

  final String codigo;
  final String? mensagem;

  Map<String, String> paraJson() => {'codigo': codigo, 'mensagem': ?mensagem};
}

class ResultadoTeste {
  const ResultadoTeste({
    required this.tipo,
    required this.status,
    required this.iniciadoEm,
    required this.concluidoEm,
    this.dados,
    this.erro,
  }) : assert(dados != null || (status != StatusTeste.ok && status != StatusTeste.parcial)),
       assert(erro != null || status != StatusTeste.erro);

  factory ResultadoTeste.falha(TipoTeste tipo, DateTime iniciadoEm, String codigo) => ResultadoTeste(
    tipo: tipo,
    status: StatusTeste.erro,
    iniciadoEm: iniciadoEm,
    concluidoEm: DateTime.now(),
    erro: ErroTeste(codigo),
  );

  static const versaoContrato = '1.0';

  final TipoTeste tipo;
  final StatusTeste status;
  final DateTime iniciadoEm;
  final DateTime concluidoEm;
  final Map<String, Object>? dados;
  final ErroTeste? erro;

  Map<String, Object> paraJson() => {
    'schema_versao': versaoContrato,
    'tipo': tipo.codigo,
    'status': status.codigo,
    'iniciado_em': iniciadoEm.toUtc().toIso8601String(),
    'concluido_em': concluidoEm.toUtc().toIso8601String(),
    'dados': ?dados,
    'erro': ?erro?.paraJson(),
  };
}

double umaCasa(double valor) => (valor * 10).round() / 10;

class ResultadoRecusado implements Exception {
  const ResultadoRecusado();
}
