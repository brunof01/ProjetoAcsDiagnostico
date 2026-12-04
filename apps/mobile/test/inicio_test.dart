import 'package:acsmobile/telas/inicio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a tela inicial abre o termo de uso só para leitura e volta', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TelaInicio(nome: 'Maria Silva')));

    await tester.ensureVisible(find.text('Termo de uso'));
    await tester.tap(find.text('Termo de uso'));
    await tester.pumpAndSettle();

    expect(find.text('Você aceitou este termo no seu primeiro acesso.'), findsOneWidget);
    expect(find.textContaining('Quem vê: apenas a equipe de suporte'), findsOneWidget);
    expect(find.byType(Checkbox), findsNothing);

    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();

    expect(find.text('Olá, Maria'), findsOneWidget);
  });
}
