// Caixa colorida com ícone para dicas e mensagens de erro.

import 'package:flutter/material.dart';

import '../tema.dart';

enum TipoAviso { dica, erro }

class Aviso extends StatelessWidget {
  const Aviso(this.mensagem, {super.key, this.tipo = TipoAviso.erro});

  final String mensagem;
  final TipoAviso tipo;

  @override
  Widget build(BuildContext context) {
    final cores = CoresAcs.de(context);
    final status = tipo == TipoAviso.dica ? cores.alerta : cores.erro;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: status.fundo,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: status.borda),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(tipo == TipoAviso.dica ? Icons.lightbulb_outline : Icons.error_outline, size: 20, color: status.cor),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              mensagem,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: status.cor, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}
