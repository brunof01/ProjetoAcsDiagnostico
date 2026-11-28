import 'dart:io';

import 'package:acsmobile/contrato/resultado.dart';
import 'package:acsmobile/core/conta.dart';
import 'package:acsmobile/core/diagnostico.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<int> _tentativas(List<Object?> respostas) async {
  var chamadas = 0;
  await gravarComNovasTentativas(() async {
    final resposta = respostas[chamadas++];
    if (resposta != null) throw resposta;
  }, espera: (_) => Duration.zero);
  return chamadas;
}

PostgrestException _postgres(String codigo) => PostgrestException(message: 'falha', code: codigo);

Matcher _falhaConta(String trecho) =>
    throwsA(isA<FalhaConta>().having((falha) => falha.mensagem, 'mensagem', contains(trecho)));

void main() {
  test('grava de primeira', () async {
    expect(await _tentativas([null]), 1);
  });

  test('tenta de novo quando a rede falha e para quando grava', () async {
    expect(await _tentativas([const SocketException('sem rede'), _postgres('503'), null]), 3);
  });

  test('duplicado conta como entregue', () async {
    expect(await _tentativas([const SocketException('sem rede'), _postgres('23505')]), 2);
  });

  test('atendimento encerrado para na hora', () {
    expect(_tentativas([_postgres('42501')]), _falhaConta('não está mais disponível'));
  });

  test('formato recusado pelo banco avisa sem tentar de novo', () {
    expect(_tentativas([_postgres('23514'), null]), throwsA(isA<ResultadoRecusado>()));
  });

  test('desiste depois de 5 tentativas sem rede', () {
    expect(
      _tentativas(List.filled(5, const SocketException('sem rede'))),
      _falhaConta('Não foi possível conectar'),
    );
  });

  test('UUID gerado no app é v4 e não se repete', () {
    final formato = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$');
    final primeiro = novoUuid();
    expect(primeiro, matches(formato));
    expect(novoUuid(), isNot(primeiro));
  });
}
