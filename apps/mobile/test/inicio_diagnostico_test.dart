import 'package:acsmobile/telas/inicio_diagnostico.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('em dados móveis, o Iniciar avisa do consumo e fechar o aviso não começa nada', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TelaInicioDiagnostico(
          sessaoId: 'sessao',
          testes: const ['aparelho', 'velocidade'],
          emDadosMoveis: () async => true,
        ),
      ),
    );

    await tester.tap(find.text('Iniciar'));
    await tester.pumpAndSettle();

    expect(find.text('Você está usando dados móveis'), findsOneWidget);
    expect(find.text('Pular velocidade'), findsOneWidget);
    expect(find.text('Fazer o teste'), findsOneWidget);

    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();

    expect(find.text('Você está usando dados móveis'), findsNothing);
    expect(find.text('Pronto para começar'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('o texto da localização só aparece quando o Android ainda vai perguntar', (tester) async {
    for (final (vaiPedir, esperado) in [(true, findsOneWidget), (false, findsNothing)]) {
      await tester.pumpWidget(
        MaterialApp(
          home: TelaInicioDiagnostico(
            key: UniqueKey(),
            sessaoId: 'sessao',
            testes: const ['aparelho', 'wifi_atual'],
            vaiPedirLocalizacao: () async => vaiPedir,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('acesso à localização'), esperado);
    }
  });
}
