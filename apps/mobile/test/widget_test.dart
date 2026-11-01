import 'package:flutter_test/flutter_test.dart';

import 'package:acsmobile/main.dart';

void main() {
  testWidgets('Tela inicial mostra as chaves do Supabase como não configuradas sem env.json', (tester) async {
    await tester.pumpWidget(const AcsApp());

    expect(find.text('ACS Diagnóstico'), findsOneWidget);
    expect(find.text('SUPABASE_URL'), findsOneWidget);
    expect(find.text('SUPABASE_PUBLISHABLE_KEY'), findsOneWidget);
    expect(find.text('não configurada'), findsNWidgets(2));
  });
}
