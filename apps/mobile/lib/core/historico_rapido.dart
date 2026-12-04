// Últimos testes rápidos de velocidade, guardados só no aparelho e apagados quando o cliente sai do app.

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

typedef TesteRapido = ({
  DateTime quando,
  double? downloadMbps,
  double? uploadMbps,
  double? latenciaMs,
  double? jitterMs,
  bool redeMovel,
});

const _chave = 'testes_rapidos';
const _guardados = 10;

Future<List<TesteRapido>> lerTestesRapidos() async {
  try {
    return decodificarTestesRapidos(await SharedPreferencesAsync().getString(_chave));
  } on Exception {
    return const [];
  }
}

Future<List<TesteRapido>> guardarTesteRapido(TesteRapido teste) async {
  final testes = comTesteNovo(await lerTestesRapidos(), teste);
  try {
    await SharedPreferencesAsync().setString(_chave, codificarTestesRapidos(testes));
  } on Exception {
    return testes;
  }
  return testes;
}

Future<void> apagarTestesRapidos() async {
  try {
    await SharedPreferencesAsync().remove(_chave);
  } on Exception {
    return;
  }
}

List<TesteRapido> comTesteNovo(List<TesteRapido> anteriores, TesteRapido novo) =>
    [novo, ...anteriores].take(_guardados).toList();

String codificarTestesRapidos(List<TesteRapido> testes) => jsonEncode([
  for (final teste in testes)
    {
      'quando': teste.quando.toUtc().toIso8601String(),
      'download_mbps': ?teste.downloadMbps,
      'upload_mbps': ?teste.uploadMbps,
      'latencia_ms': ?teste.latenciaMs,
      'jitter_ms': ?teste.jitterMs,
      'rede_movel': teste.redeMovel,
    },
]);

List<TesteRapido> decodificarTestesRapidos(String? texto) {
  if (texto == null) return const [];
  try {
    final lista = jsonDecode(texto);
    if (lista is! List) return const [];
    return [
      for (final item in lista.whereType<Map<String, Object?>>())
        if (DateTime.tryParse('${item['quando']}') case final quando?)
          (
            quando: quando.toLocal(),
            downloadMbps: _numero(item['download_mbps']),
            uploadMbps: _numero(item['upload_mbps']),
            latenciaMs: _numero(item['latencia_ms']),
            jitterMs: _numero(item['jitter_ms']),
            redeMovel: item['rede_movel'] == true,
          ),
    ];
  } on FormatException {
    return const [];
  }
}

double? _numero(Object? valor) => valor is num ? valor.toDouble() : null;
