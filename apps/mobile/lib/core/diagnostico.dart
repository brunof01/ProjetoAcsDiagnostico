// Diagnóstico com código no Supabase: resgate do código, início, envio de cada resultado e fim da sessão.

import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../contrato/resultado.dart';
import 'aparelho.dart';
import 'conta.dart';

const _codigoInvalido = 'Código inválido ou expirado. Confira o código com o atendente.';
const _atendimentoEncerrado = 'Este atendimento não está mais disponível. Peça um novo código ao atendente.';
const _semConexao = 'Não foi possível conectar. Confira a internet e tente de novo.';

const _tentativasDeEnvio = 5;
const _limiteDoEnvio = Duration(seconds: 15);

SupabaseClient get _supabase => Supabase.instance.client;

final _aleatorio = Random.secure();

Future<({String sessaoId, List<String> testes})> resgatarCodigo(String codigo) async {
  final aparelho = await dadosDoAparelho();
  final Object? resposta;
  try {
    resposta = await _supabase.rpc('resgatar_codigo', params: {'codigo': codigo, 'aparelho': aparelho});
  } on Exception {
    throw const FalhaConta(_semConexao);
  }
  if (resposta is! Map) throw const FalhaConta(_codigoInvalido);
  return (
    sessaoId: resposta['sessao_id'] as String,
    testes: List<String>.from(resposta['testes'] as List? ?? const []),
  );
}

Future<void> iniciarDiagnostico(String sessaoId) => _avancar('iniciar_diagnostico', sessaoId);

Future<void> finalizarDiagnostico(String sessaoId) => _avancar('finalizar_diagnostico', sessaoId);

Future<void> _avancar(String funcao, String sessaoId) async {
  final Object? avancou;
  try {
    avancou = await _supabase.rpc(funcao, params: {'sessao_id': sessaoId});
  } on Exception {
    throw const FalhaConta(_semConexao);
  }
  if (avancou != true) throw const FalhaConta(_atendimentoEncerrado);
}

Future<void> enviarResultado(String sessaoId, ResultadoTeste resultado) {
  final linha = {'id': novoUuid(), 'sessao_id': sessaoId, ...resultado.paraJson()};
  return gravarComNovasTentativas(
    () => _supabase.from('resultados_teste').insert(linha).timeout(_limiteDoEnvio),
  );
}

@visibleForTesting
Future<void> gravarComNovasTentativas(
  Future<void> Function() gravar, {
  Duration Function(int tentativa) espera = _espera,
}) async {
  for (var tentativa = 1; ; tentativa++) {
    try {
      await gravar();
      return;
    } on PostgrestException catch (erro) {
      final codigo = erro.code ?? '';
      if (codigo == '23505') return;
      if (codigo == '42501') throw const FalhaConta(_atendimentoEncerrado);
      if (codigo.startsWith('22') || codigo.startsWith('23')) throw const ResultadoRecusado();
      if (tentativa == _tentativasDeEnvio) throw const FalhaConta(_semConexao);
    } on Exception {
      if (tentativa == _tentativasDeEnvio) throw const FalhaConta(_semConexao);
    }
    await Future<void>.delayed(espera(tentativa));
  }
}

Duration _espera(int tentativa) => Duration(seconds: 2 * tentativa);

@visibleForTesting
String novoUuid() {
  final bytes = List<int>.generate(16, (_) => _aleatorio.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-'
      '${hex.substring(16, 20)}-${hex.substring(20)}';
}
