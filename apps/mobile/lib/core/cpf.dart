// CPF no app: máscara de digitação e conversão no e-mail interno usado no login.

import 'package:flutter/services.dart';

const _dominioEmail = 'clientes.acsdiag.local';

String apenasDigitos(String valor) => valor.replaceAll(RegExp(r'\D'), '');

String emailInterno(String cpf) => '${apenasDigitos(cpf)}@$_dominioEmail';

String formatarCpf(String valor) {
  final digitos = apenasDigitos(valor);
  final texto = StringBuffer();
  for (var i = 0; i < digitos.length && i < 11; i++) {
    if (i == 3 || i == 6) texto.write('.');
    if (i == 9) texto.write('-');
    texto.write(digitos[i]);
  }
  return texto.toString();
}

class CpfInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final texto = formatarCpf(newValue.text);
    return TextEditingValue(text: texto, selection: TextSelection.collapsed(offset: texto.length));
  }
}
