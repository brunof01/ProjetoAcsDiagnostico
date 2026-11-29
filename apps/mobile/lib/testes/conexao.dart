// Teste conexao: como o celular está ligado à rede e se há VPN ativa (contracts/schemas/dados/conexao.v1.schema.json).

import 'package:connectivity_plus/connectivity_plus.dart';

import '../contrato/resultado.dart';

Future<ResultadoTeste> testarConexao() async {
  final iniciadoEm = DateTime.now();
  final redes = await Connectivity().checkConnectivity();
  return resultadoDaConexao(redes, iniciadoEm, DateTime.now());
}

Future<bool> usandoDadosMoveis() async {
  try {
    return _tipoConexao(await Connectivity().checkConnectivity()) == 'movel';
  } on Exception {
    return false;
  }
}

ResultadoTeste resultadoDaConexao(List<ConnectivityResult> redes, DateTime iniciadoEm, DateTime concluidoEm) {
  return ResultadoTeste(
    tipo: TipoTeste.conexao,
    status: StatusTeste.ok,
    iniciadoEm: iniciadoEm,
    concluidoEm: concluidoEm,
    dados: {'tipo_conexao': _tipoConexao(redes), 'vpn_ativa': redes.contains(ConnectivityResult.vpn)},
  );
}

String _tipoConexao(List<ConnectivityResult> redes) {
  if (redes.contains(ConnectivityResult.wifi)) return 'wifi';
  if (redes.contains(ConnectivityResult.ethernet)) return 'ethernet';
  if (redes.contains(ConnectivityResult.mobile)) return 'movel';
  if (redes.every((rede) => rede == ConnectivityResult.none)) return 'nenhuma';
  return 'outra';
}
