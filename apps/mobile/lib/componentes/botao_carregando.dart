// Botão principal que mostra um indicador de carregamento enquanto a ação está em andamento.

import 'package:flutter/material.dart';

class BotaoCarregando extends StatelessWidget {
  const BotaoCarregando({super.key, required this.rotulo, required this.aoTocar, this.carregando = false});

  final String rotulo;
  final VoidCallback? aoTocar;
  final bool carregando;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return FilledButton(
      onPressed: carregando ? null : aoTocar,
      style: carregando
          ? FilledButton.styleFrom(
              disabledBackgroundColor: esquema.primary,
              disabledForegroundColor: esquema.onPrimary,
            )
          : null,
      child: carregando
          ? SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5, color: esquema.onPrimary),
            )
          : Text(rotulo),
    );
  }
}
