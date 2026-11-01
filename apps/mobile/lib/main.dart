import 'package:flutter/material.dart';

import 'core/env.dart';

void main() {
  runApp(const AcsApp());
}

class AcsApp extends StatelessWidget {
  const AcsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ACS Diagnóstico',
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F6B5C))),
      home: const TelaInicial(),
    );
  }
}

class TelaInicial extends StatelessWidget {
  const TelaInicial({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final tudoPreenchido = Env.supabaseUrlPreenchida && Env.supabasePublishableKeyPreenchida;

    return Scaffold(
      appBar: AppBar(title: const Text('ACS Diagnóstico')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('O login e as telas do app chegam na Etapa 1.', style: tema.textTheme.bodyLarge),
          const SizedBox(height: 24),
          Text('Conexão com o Supabase', style: tema.textTheme.titleMedium),
          _LinhaEnv(nome: 'SUPABASE_URL', preenchida: Env.supabaseUrlPreenchida),
          _LinhaEnv(nome: 'SUPABASE_PUBLISHABLE_KEY', preenchida: Env.supabasePublishableKeyPreenchida),
          if (!tudoPreenchido)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Preencha apps/mobile/env.json e rode com --dart-define-from-file=env.json.',
                style: tema.textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}

class _LinhaEnv extends StatelessWidget {
  const _LinhaEnv({required this.nome, required this.preenchida});

  final String nome;
  final bool preenchida;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        preenchida ? Icons.check_circle : Icons.error_outline,
        color: preenchida ? cores.primary : cores.error,
      ),
      title: Text(nome, style: const TextStyle(fontFamily: 'monospace')),
      trailing: Text(preenchida ? 'configurada' : 'não configurada'),
    );
  }
}
