import 'dart:async';

import 'package:acsmobile/contrato/resultado.dart';
import 'package:acsmobile/core/conta.dart';
import 'package:acsmobile/telas/execucao_diagnostico.dart';
import 'package:acsmobile/testes/orquestrador.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _encerrado = 'Este atendimento não está mais disponível. Peça um novo código ao atendente.';

Teste _aparelho(Future<void> liberar) => (
  tipo: TipoTeste.aparelho,
  rotulo: 'Informações do celular',
  executar: () async {
    await liberar;
    return ResultadoTeste(
      tipo: TipoTeste.aparelho,
      status: StatusTeste.ok,
      iniciadoEm: DateTime.now(),
      concluidoEm: DateTime.now(),
      dados: const {'fabricante': 'Samsung'},
    );
  },
);

bool _podeVoltar(WidgetTester tester) =>
    tester.widget<PopScope>(find.byWidgetPredicate((widget) => widget is PopScope)).canPop;

void main() {
  testWidgets('mostra o andamento e, no fim, que o provedor recebeu os resultados', (tester) async {
    final liberar = Completer<void>();
    final enviados = <ResultadoTeste>[];
    await tester.pumpWidget(
      MaterialApp(
        home: TelaExecucaoDiagnostico(
          sessaoId: 'sessao',
          testes: [_aparelho(liberar.future)],
          enviar: (_, resultado) async => enviados.add(resultado),
          finalizar: (_) async {},
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Testando sua conexão'), findsOneWidget);
    expect(find.text('Informações do celular'), findsOneWidget);
    expect(find.text('Testando'), findsOneWidget);
    expect(find.text('0 de 1'), findsOneWidget);
    expect(_podeVoltar(tester), isFalse);

    liberar.complete();
    await tester.pumpAndSettle();

    expect(find.text('Diagnóstico concluído'), findsOneWidget);
    expect(find.text('O seu provedor já recebeu os resultados.'), findsOneWidget);
    expect(enviados, hasLength(1));
  });

  testWidgets('atendimento encerrado no meio mostra o motivo e libera a volta', (tester) async {
    var finalizou = false;
    await tester.pumpWidget(
      MaterialApp(
        home: TelaExecucaoDiagnostico(
          sessaoId: 'sessao',
          testes: [_aparelho(Future.value())],
          enviar: (_, _) async => throw const FalhaConta(_encerrado),
          finalizar: (_) async => finalizou = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Diagnóstico interrompido'), findsOneWidget);
    expect(find.text(_encerrado), findsOneWidget);
    expect(find.text('Não foi possível'), findsOneWidget);
    expect(find.text('Voltar ao início'), findsOneWidget);
    expect(_podeVoltar(tester), isTrue);
    expect(finalizou, isFalse);
  });
}
