// Teste aparelho: fabricante, modelo, versão do sistema e do app (contracts/schemas/dados/aparelho.v1.schema.json).

import '../contrato/resultado.dart';
import '../core/aparelho.dart';

const _camposObrigatorios = ['fabricante', 'modelo', 'sistema', 'versao_sistema', 'versao_app'];

Future<ResultadoTeste> testarAparelho() async {
  final iniciadoEm = DateTime.now();
  final dados = await dadosDoAparelho();
  return resultadoDoAparelho(dados, iniciadoEm, DateTime.now());
}

ResultadoTeste resultadoDoAparelho(Map<String, Object> dados, DateTime iniciadoEm, DateTime concluidoEm) {
  if (dados.isEmpty) {
    return ResultadoTeste(
      tipo: TipoTeste.aparelho,
      status: StatusTeste.erro,
      iniciadoEm: iniciadoEm,
      concluidoEm: concluidoEm,
      erro: const ErroTeste('leitura_falhou'),
    );
  }
  return ResultadoTeste(
    tipo: TipoTeste.aparelho,
    status: _camposObrigatorios.every(dados.containsKey) ? StatusTeste.ok : StatusTeste.parcial,
    iniciadoEm: iniciadoEm,
    concluidoEm: concluidoEm,
    dados: dados,
  );
}
