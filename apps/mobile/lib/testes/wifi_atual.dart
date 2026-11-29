// Teste wifi_atual: endereços, sinal, faixa, canal e velocidade de link do Wi-Fi e, com a localização liberada, nome e identificador da rede (contracts/schemas/dados/wifi_atual.v1.schema.json).

import '../contrato/resultado.dart';
import '../core/localizacao.dart';
import '../core/plataforma.dart';
import '../core/wifi.dart';
import '../platform/wifi_detalhes_service.dart';

Future<ResultadoTeste> testarWifiAtual() async {
  final iniciadoEm = DateTime.now();
  if (!Plataforma.ehAndroid && !Plataforma.ehIos) {
    return ResultadoTeste(
      tipo: TipoTeste.wifiAtual,
      status: StatusTeste.naoSuportado,
      iniciadoEm: iniciadoEm,
      concluidoEm: DateTime.now(),
    );
  }
  final permitida = await localizacaoPermitida();
  final rede = await lerRedeWifi(comNome: permitida);
  final detalhes = await WifiDetalhesService().ler();
  return resultadoDoWifi(rede, detalhes, permitida, iniciadoEm, DateTime.now());
}

ResultadoTeste resultadoDoWifi(
  RedeWifi rede,
  WifiDetalhes detalhes,
  bool permitida,
  DateTime iniciadoEm,
  DateTime concluidoEm,
) {
  if (rede.ipLocal == null && rede.gateway == null) {
    return ResultadoTeste(
      tipo: TipoTeste.wifiAtual,
      status: StatusTeste.erro,
      iniciadoEm: iniciadoEm,
      concluidoEm: concluidoEm,
      erro: const ErroTeste('sem_wifi'),
    );
  }
  final frequencia = switch (detalhes.frequenciaMhz) {
    final valor? when valor >= 2400 && valor <= 7200 => valor,
    _ => null,
  };
  final faixa = frequencia == null ? null : faixaECanal(frequencia);
  return ResultadoTeste(
    tipo: TipoTeste.wifiAtual,
    status: rede.ipLocal != null && rede.gateway != null ? StatusTeste.ok : StatusTeste.parcial,
    iniciadoEm: iniciadoEm,
    concluidoEm: concluidoEm,
    dados: {
      'ip_local': ?rede.ipLocal,
      'gateway': ?rede.gateway,
      'permissao_localizacao': permitida ? 'concedida' : 'negada',
      'ssid': ?rede.ssid,
      'bssid': ?rede.bssid,
      'rssi_dbm': ?detalhes.rssiDbm,
      'frequencia_mhz': ?frequencia,
      'faixa': ?faixa?.faixa,
      'canal': ?faixa?.canal,
      'link_mbps': ?detalhes.linkMbps,
      'suporta_5ghz': ?detalhes.suporta5ghz,
    },
  );
}
