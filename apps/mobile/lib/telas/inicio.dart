// Tela inicial do cliente logado: saudação e as ações disponíveis.

import 'package:flutter/material.dart';

import '../componentes/logo.dart';
import '../core/aparencia.dart';
import '../core/conta.dart';
import 'codigo.dart';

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
    final escuro = tema.brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Logo(tamanho: 32),
            const SizedBox(width: 12),
            Text('ACS Diagnóstico', style: tema.textTheme.titleMedium),
          ],
        ),
        actions: [
          IconButton(
            tooltip: escuro ? 'Usar tema claro' : 'Usar tema escuro',
            icon: Icon(escuro ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
            onPressed: () => escolherAparencia(escuro ? ThemeMode.light : ThemeMode.dark),
          ),
          TextButton(onPressed: () => _confirmarSaida(context), child: const Text('Sair')),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        children: [
          Text('Olá, ${nome.split(' ').first}', style: tema.textTheme.headlineSmall),
          const SizedBox(height: 24),
          _CartaoAcao(
            icone: Icons.support_agent,
            titulo: 'Diagnóstico com código',
            descricao: 'Use quando o atendente do seu provedor passar um código de 6 dígitos.',
            aoTocar: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const TelaCodigo()),
            ),
          ),
        ],
      ),
    );
  }
}

class _CartaoAcao extends StatelessWidget {
  const _CartaoAcao({required this.icone, required this.titulo, required this.descricao, required this.aoTocar});

  final IconData icone;
  final String titulo;
  final String descricao;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: aoTocar,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(icone, color: tema.colorScheme.primary),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo, style: tema.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      descricao,
                      style: tema.textTheme.bodyMedium?.copyWith(color: tema.colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, color: tema.colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
