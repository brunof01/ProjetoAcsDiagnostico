// Tela inicial do cliente logado.

import 'package:flutter/material.dart';

import '../core/conta.dart';

class TelaInicio extends StatelessWidget {
  const TelaInicio({super.key, required this.nome});

  final String nome;

  Future<void> _confirmarSaida(BuildContext context) async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: const Text('Sair do app?'),
        content: const Text('Para entrar de novo, você vai precisar da sua senha.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(contexto, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(contexto, true), child: const Text('Sair')),
        ],
      ),
    );
    if (confirmou ?? false) await sair();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('ACS Diagnóstico'),
        actions: [TextButton(onPressed: () => _confirmarSaida(context), child: const Text('Sair'))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text('Olá, ${nome.split(' ').first}!', style: tema.textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text('Os testes de conexão chegam nas próximas versões do app.'),
        ],
      ),
    );
  }
}
