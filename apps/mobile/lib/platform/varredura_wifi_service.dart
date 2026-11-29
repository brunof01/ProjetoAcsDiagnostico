// Interface para a varredura das redes Wi-Fi ao redor, que só o Android permite; o pacote wifi_scan fica isolado aqui.

import 'dart:async';

import 'package:wifi_scan/wifi_scan.dart';

import '../core/plataforma.dart';

typedef RedeVista = ({String ssid, String bssid, int frequenciaMhz, int nivelDbm});

enum FalhaVarredura { naoSuportada, semPermissao, localizacaoDesligada, falhou }

typedef Varredura = ({List<RedeVista> redes, FalhaVarredura? falha});

abstract interface class VarreduraWifiService {
  factory VarreduraWifiService() => Plataforma.ehAndroid ? const _VarreduraAndroid() : const _SemVarredura();

  Future<Varredura> varrer();
}

final class _VarreduraAndroid implements VarreduraWifiService {
  const _VarreduraAndroid();

  static const _espera = Duration(seconds: 8);

  @override
  Future<Varredura> varrer() async {
    final scan = WiFiScan.instance;
    try {
      final falha = _falha(await scan.canGetScannedResults(askPermissions: false));
      if (falha != null) return (redes: const <RedeVista>[], falha: falha);
      if (await scan.canStartScan(askPermissions: false) == CanStartScan.yes) await _varrerDeNovo(scan);
      final pontos = await scan.getScannedResults();
      return (
        redes: [
          for (final ponto in pontos)
            (ssid: ponto.ssid, bssid: ponto.bssid, frequenciaMhz: ponto.frequency, nivelDbm: ponto.level),
        ],
        falha: null,
      );
    } on Exception {
      return (redes: const <RedeVista>[], falha: FalhaVarredura.falhou);
    }
  }

  Future<void> _varrerDeNovo(WiFiScan scan) async {
    final novas = scan.onScannedResultsAvailable.skip(1).timeout(_espera).first..ignore();
    if (!await scan.startScan()) return;
    try {
      await novas;
    } on TimeoutException {
      return;
    }
  }

  FalhaVarredura? _falha(CanGetScannedResults pode) => switch (pode) {
    CanGetScannedResults.yes => null,
    CanGetScannedResults.notSupported => FalhaVarredura.naoSuportada,
    CanGetScannedResults.noLocationServiceDisabled => FalhaVarredura.localizacaoDesligada,
    CanGetScannedResults.noLocationPermissionRequired ||
    CanGetScannedResults.noLocationPermissionDenied ||
    CanGetScannedResults.noLocationPermissionUpgradeAccuracy => FalhaVarredura.semPermissao,
  };
}

final class _SemVarredura implements VarreduraWifiService {
  const _SemVarredura();

  @override
  Future<Varredura> varrer() async => (redes: const <RedeVista>[], falha: FalhaVarredura.naoSuportada);
}
