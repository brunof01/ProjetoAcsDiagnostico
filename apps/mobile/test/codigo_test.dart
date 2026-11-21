import 'package:acsmobile/telas/codigo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Continuar só ativa com 6 dígitos e o campo aceita só números', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TelaCodigo()));
    FilledButton botao() => tester.widget<FilledButton>(find.byType(FilledButton));

    expect(botao().onPressed, isNull);

    await tester.enterText(find.byType(TextField), '12a34');
    await tester.pump();
    expect(find.text('1234'), findsOneWidget);
    expect(botao().onPressed, isNull);

    await tester.enterText(find.byType(TextField), '12345678');
    await tester.pump();
    expect(find.text('123456'), findsOneWidget);
    expect(botao().onPressed, isNotNull);
  });
}
