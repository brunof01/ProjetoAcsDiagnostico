import 'package:acsmobile/core/cpf.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatarCpf', () {
    test('formata os 11 dígitos', () => expect(formatarCpf('52998224725'), '529.982.247-25'));
    test('formata o que já foi digitado', () {
      expect(formatarCpf('529'), '529');
      expect(formatarCpf('5299'), '529.9');
      expect(formatarCpf('5299822472'), '529.982.247-2');
    });
    test('ignora o que não é dígito e corta em 11', () {
      expect(formatarCpf('529.982.247-25'), '529.982.247-25');
      expect(formatarCpf('5a2b9 98'), '529.98');
      expect(formatarCpf('529982247251234'), '529.982.247-25');
    });
  });

  test('CpfInputFormatter aplica a máscara e põe o cursor no fim', () {
    final resultado = CpfInputFormatter().formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(text: '52998224725'),
    );
    expect(resultado.text, '529.982.247-25');
    expect(resultado.selection.baseOffset, resultado.text.length);
  });

  test('emailInterno usa só os dígitos do CPF', () {
    expect(emailInterno('529.982.247-25'), '52998224725@clientes.acsdiag.local');
  });
}
