// Diagnóstico com código no Supabase: resgate do código, início e fim da sessão.

import 'package:supabase_flutter/supabase_flutter.dart';

import 'aparelho.dart';
import 'conta.dart';

const _codigoInvalido = 'Código inválido ou expirado. Confira o código com o atendente.';
const _atendimentoEncerrado = 'Este atendimento não está mais disponível. Peça um novo código ao atendente.';
const _semConexao = 'Não foi possível conectar. Confira a internet e tente de novo.';

SupabaseClient get _supabase => Supabase.instance.client;

Future<String> resgatarCodigo(String codigo) async {
  final aparelho = await resumoDoAparelho();
  final Object? resposta;
  try {
    resposta = await _supabase.rpc('resgatar_codigo', params: {'codigo': codigo, 'aparelho': aparelho});
  } on Exception {
    throw const FalhaConta(_semConexao);
  }
  if (resposta is! Map) throw const FalhaConta(_codigoInvalido);
  return resposta['sessao_id'] as String;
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
