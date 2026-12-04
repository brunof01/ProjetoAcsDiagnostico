// Aviso de consumo antes do teste de velocidade em dados móveis: fecha com true para fazer o teste e false para não fazer.

import 'package:flutter/material.dart';

class AvisoDadosMoveis extends StatelessWidget {
  const AvisoDadosMoveis({super.key, required this.recusar, this.complemento});

  final String recusar;

  /// Frase acrescentada ao fim do texto do aviso.
  final String? complemento;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Você está usando dados móveis'),
      content: Text(
        ['O teste de velocidade pode gastar algumas centenas de MB do seu plano.', ?complemento].join(' '),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(recusar)),
        FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Fazer o teste')),
      ],
    );
  }
}
