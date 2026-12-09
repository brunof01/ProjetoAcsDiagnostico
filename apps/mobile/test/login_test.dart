import 'package:acsmobile/componentes/abertura.dart';
import 'package:acsmobile/tema.dart';
import 'package:acsmobile/telas/login.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Entrar só ativa com CPF completo e senha', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TelaLogin()));
    FilledButton botao() => tester.widget<FilledButton>(find.byType(FilledButton));

    expect(botao().onPressed, isNull);

    await tester.enterText(find.widgetWithText(TextField, 'CPF'), '52998224725');
    await tester.pump();
    expect(find.text('529.982.247-25'), findsOneWidget);
    expect(botao().onPressed, isNull);

    await tester.enterText(find.widgetWithText(TextField, 'Senha'), 'K7M4P9QX');
    await tester.pump();
    expect(botao().onPressed, isNotNull);
  });

  testWidgets('a abertura anima só na primeira tela e termina no login', (tester) async {
    final capa = find.byWidgetPredicate((widget) => widget is ColoredBox && widget.color == corTopo);
    aberturaPendente = true;
    await tester.pumpWidget(const MaterialApp(home: TelaLogin()));

    expect(aberturaPendente, isFalse);
    await tester.pump(const Duration(milliseconds: 300));
    expect(capa, findsOneWidget);

    await tester.pumpAndSettle();
    expect(capa, findsNothing);
    expect(find.text('Entrar'), findsOneWidget);
  });
}
