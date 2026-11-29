// Endereços e identificação da rede Wi-Fi em que o celular está, com os valores falsos do Android descartados.

import 'dart:io';

import 'package:network_info_plus/network_info_plus.dart';

typedef RedeWifi = ({String? ipLocal, String? gateway, String? ssid, String? bssid});

const _ssidDesconhecido = '<unknown ssid>';
const _bssidOculto = '02:00:00:00:00:00';
final _formatoBssid = RegExp(r'^([0-9a-f]{2}:){5}[0-9a-f]{2}$');

Future<RedeWifi> lerRedeWifi({bool comNome = false}) async {
  final info = NetworkInfo();
  return limparRedeWifi(
    ipLocal: await _ler(info.getWifiIP),
    gateway: await _ler(info.getWifiGatewayIP),
    ssid: comNome ? await _ler(info.getWifiName) : null,
    bssid: comNome ? await _ler(info.getWifiBSSID) : null,
  );
}

RedeWifi limparRedeWifi({String? ipLocal, String? gateway, String? ssid, String? bssid}) =>
    (ipLocal: _ip(ipLocal), gateway: _ip(gateway), ssid: _ssid(ssid), bssid: _bssid(bssid));

({String faixa, int canal})? faixaECanal(int frequenciaMhz) => switch (frequenciaMhz) {
  2484 => (faixa: '2.4', canal: 14),
  >= 2412 && <= 2472 => (faixa: '2.4', canal: (frequenciaMhz - 2407) ~/ 5),
  >= 5160 && <= 5885 => (faixa: '5', canal: (frequenciaMhz - 5000) ~/ 5),
  >= 5955 && <= 7115 => (faixa: '6', canal: (frequenciaMhz - 5950) ~/ 5),
  _ => null,
};

Future<String?> _ler(Future<String?> Function() leitura) async {
  try {
    return await leitura();
  } on Exception {
    return null;
  }
}

String? _ip(String? valor) {
  final endereco = InternetAddress.tryParse(valor?.trim() ?? '');
  if (endereco == null || endereco.address == '0.0.0.0') return null;
  return endereco.address;
}

String? _ssid(String? valor) {
  var nome = valor?.trim() ?? '';
  if (nome.length >= 2 && nome.startsWith('"') && nome.endsWith('"')) nome = nome.substring(1, nome.length - 1);
  return nome.isEmpty || nome == _ssidDesconhecido ? null : nome;
}

String? _bssid(String? valor) {
  final identificador = valor?.trim().toLowerCase() ?? '';
  return identificador == _bssidOculto || !_formatoBssid.hasMatch(identificador) ? null : identificador;
}
