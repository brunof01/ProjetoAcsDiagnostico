import 'dart:async';

import 'package:acsmobile/core/conta.dart';
import 'package:acsmobile/telas/codigo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void _simularCopiado(WidgetTester tester, String texto) {
  final mensageiro = tester.binding.defaultBinaryMessenger;
  mensageiro.setMockMethodCallHandler(SystemChannels.platform, (chamada) async {
    return chamada.method == 'Clipboard.getData' ? {'text': texto} : null;
  });
  addTearDown(() => mensageiro.setMockMethodCallHandler(SystemChannels.platform, null));
}

void main() {
  testWidgets('o campo aceita só números e, no 6º dígito, conecta sozinho', (tester) async {
    final enviados = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: TelaCodigo(
          resgatar: (codigo) async {
            enviados.add(codigo);
            throw const FalhaConta('Código inválido ou expirado.');
          },
        ),
      ),
    );
    FilledButton botao() => tester.widget<FilledButton>(find.byType(FilledButton));

    expect(botao().onPressed, isNull);

    await tester.enterText(find.byType(TextField), '12a34');
    await tester.pump();
    expect(find.text('1234'), findsOneWidget);
    expect(botao().onPressed, isNull);
    expect(enviados, isEmpty);

    await tester.enterText(find.byType(TextField), '12345678');
    await tester.pump();
    expect(enviados, ['123456']);
    expect(find.text('Código inválido ou expirado.'), findsOneWidget);
    expect(botao().onPressed, isNull);
  });

  test('acha o código de 6 dígitos no texto copiado', () {
    expect(codigoDoTexto('123456'), '123456');
    expect(codigoDoTexto('123 456'), '123456');
    expect(codigoDoTexto('123-456'), '123456');
    expect(codigoDoTexto('Seu código é 123 456, válido por 10 minutos.'), '123456');
    expect(codigoDoTexto('12345678'), isNull);
    expect(codigoDoTexto('12345'), isNull);
    expect(codigoDoTexto('olá'), isNull);
  });

  testWidgets('Colar código preenche as caixas e já conecta', (tester) async {
    _simularCopiado(tester, 'Seu código é 123 456');
    final enviados = <String>[];
    final resposta = Completer<({String sessaoId, List<String> testes})>();
    await tester.pumpWidget(
      MaterialApp(
        home: TelaCodigo(
          resgatar: (codigo) {
            enviados.add(codigo);
            return resposta.future;
          },
        ),
      ),
    );

    await tester.tap(find.text('Colar código'));
    await tester.pump();

    expect(find.text('123456'), findsOneWidget);
    expect(enviados, ['123456']);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('Colar sem código mostra o aviso e mantém o Conectar desativado', (tester) async {
    _simularCopiado(tester, 'olá');
    await tester.pumpWidget(const MaterialApp(home: TelaCodigo()));

    await tester.tap(find.text('Colar código'));
    await tester.pump();

    expect(find.text('O texto copiado não tem um código de 6 dígitos.'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
  });
}
