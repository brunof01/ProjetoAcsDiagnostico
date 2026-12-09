import 'package:acsmobile/core/conta.dart';
import 'package:acsmobile/telas/primeiro_acesso.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

StatusCliente _status({required bool termoPendente}) => StatusCliente(
  nome: 'Maria Silva',
  bloqueado: false,
  deveTrocarSenha: true,
  senhaExpirada: false,
  termoPendente: termoPendente,
);

void main() {
  testWidgets('no primeiro acesso, a senha só aparece depois do aceite do termo, e o voltar retorna ao termo', (
    tester,
  ) async {
    await tester.pumpWidget(MaterialApp(home: TelaPrimeiroAcesso(status: _status(termoPendente: true), aoConcluir: () {})));

    expect(find.text('Passo 1 de 2'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    FilledButton continuar() => tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Continuar'));
    expect(continuar().onPressed, isNull);

    await tester.ensureVisible(find.byType(Checkbox));
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    expect(find.text('Passo 2 de 2'), findsOneWidget);
    expect(find.text('Crie a sua senha'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));

    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();

    expect(find.text('Passo 1 de 2'), findsOneWidget);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
  });

  testWidgets('depois de um reset, vai direto para a nova senha, sem termo e sem passos', (tester) async {
    await tester.pumpWidget(MaterialApp(home: TelaPrimeiroAcesso(status: _status(termoPendente: false), aoConcluir: () {})));

    expect(find.textContaining('Crie uma senha nova'), findsOneWidget);
    expect(find.textContaining('Passo'), findsNothing);
    expect(find.byType(Checkbox), findsNothing);
    expect(find.byTooltip('Voltar'), findsNothing);
    expect(find.byType(TextField), findsNWidgets(2));
  });
}
