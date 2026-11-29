// Teste wifi_vizinhas: canal, faixa e sinal das redes Wi-Fi ao redor, sem nome nem identificador (contracts/schemas/dados/wifi_vizinhas.v1.schema.json).

import '../contrato/resultado.dart';
import '../core/wifi.dart';
import '../platform/varredura_wifi_service.dart';

Future<ResultadoTeste> testarWifiVizinhas({
  VarreduraWifiService? varredura,
  Future<RedeWifi> Function()? lerRede,
}) async {
  final iniciadoEm = DateTime.now();
  final vistas = await (varredura ?? VarreduraWifiService()).varrer();
  switch (vistas.falha) {
    case FalhaVarredura.naoSuportada:
      return ResultadoTeste(
        tipo: TipoTeste.wifiVizinhas,
        status: StatusTeste.naoSuportado,
        iniciadoEm: iniciadoEm,
        concluidoEm: DateTime.now(),
      );
    case FalhaVarredura.semPermissao:
      return ResultadoTeste.falha(TipoTeste.wifiVizinhas, iniciadoEm, 'sem_permissao');
    case FalhaVarredura.localizacaoDesligada:
      return ResultadoTeste.falha(TipoTeste.wifiVizinhas, iniciadoEm, 'localizacao_desligada');
    case FalhaVarredura.falhou:
      return ResultadoTeste.falha(TipoTeste.wifiVizinhas, iniciadoEm, 'varredura_falhou');
    case null:
      break;
  }
  final atual = await (lerRede ?? () => lerRedeWifi(comNome: true))();
  return resultadoDasVizinhas(vistas.redes, atual, iniciadoEm, DateTime.now());
}

ResultadoTeste resultadoDasVizinhas(List<RedeVista> vistas, RedeWifi atual, DateTime iniciadoEm, DateTime concluidoEm) {
  bool ehDoCliente(RedeVista rede) =>
      (atual.bssid != null && rede.bssid.toLowerCase() == atual.bssid) || (atual.ssid != null && rede.ssid == atual.ssid);

  final vizinhas = [
    for (final rede in vistas)
      if (!ehDoCliente(rede))
        if (faixaECanal(rede.frequenciaMhz) case final faixa?)
          (faixa: faixa.faixa, canal: faixa.canal, rssi: rede.nivelDbm >= -126 && rede.nivelDbm < 0 ? rede.nivelDbm : null),
  ]..sort((a, b) {
      final porFaixa = a.faixa.compareTo(b.faixa);
      if (porFaixa != 0) return porFaixa;
      final porCanal = a.canal.compareTo(b.canal);
      if (porCanal != 0) return porCanal;
      return (b.rssi ?? -127).compareTo(a.rssi ?? -127);
    });

  return ResultadoTeste(
    tipo: TipoTeste.wifiVizinhas,
    status: StatusTeste.ok,
    iniciadoEm: iniciadoEm,
    concluidoEm: concluidoEm,
    dados: {
      'redes': [
        for (final rede in vizinhas) {'canal': rede.canal, 'faixa': rede.faixa, 'rssi_dbm': ?rede.rssi},
      ],
    },
  );
}
