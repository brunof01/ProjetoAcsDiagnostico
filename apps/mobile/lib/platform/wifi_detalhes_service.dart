// Interface única para os dados de Wi-Fi lidos por código nativo: sinal, frequência, velocidade de link e suporte a 5 GHz.

import 'package:flutter/services.dart';

import '../core/plataforma.dart';

typedef WifiDetalhes = ({int? rssiDbm, int? frequenciaMhz, int? linkMbps, bool? suporta5ghz});

const WifiDetalhes semDetalhes = (rssiDbm: null, frequenciaMhz: null, linkMbps: null, suporta5ghz: null);

abstract interface class WifiDetalhesService {
  factory WifiDetalhesService() => Plataforma.ehAndroid ? const _WifiDetalhesAndroid() : const _SemWifiDetalhes();

  Future<WifiDetalhes> ler();
}

final class _WifiDetalhesAndroid implements WifiDetalhesService {
  const _WifiDetalhesAndroid();

  static const _canal = MethodChannel('acs/wifi_detalhes');

  @override
  Future<WifiDetalhes> ler() async {
    try {
      final mapa = await _canal.invokeMapMethod<String, Object?>('ler') ?? const {};
      return (
        rssiDbm: mapa['rssi_dbm'] as int?,
        frequenciaMhz: mapa['frequencia_mhz'] as int?,
        linkMbps: mapa['link_mbps'] as int?,
        suporta5ghz: mapa['suporta_5ghz'] as bool?,
      );
    } on Exception {
      return semDetalhes;
    }
  }
}

final class _SemWifiDetalhes implements WifiDetalhesService {
  const _SemWifiDetalhes();

  @override
  Future<WifiDetalhes> ler() async => semDetalhes;
}
