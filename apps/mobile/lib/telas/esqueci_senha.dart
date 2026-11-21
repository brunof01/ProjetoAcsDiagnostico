// "Esqueci a senha": orienta o cliente a falar com o provedor e mostra o telefone de suporte, se cadastrado.

import 'package:flutter/material.dart';

import '../core/conta.dart';

class TelaEsqueciSenha extends StatefulWidget {
  const TelaEsqueciSenha({super.key});

  @override
  State<TelaEsqueciSenha> createState() => _TelaEsqueciSenhaState();
}

class _TelaEsqueciSenhaState extends State<TelaEsqueciSenha> {
  late final _provedor = buscarProvedor();

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: FutureBuilder(
        future: _provedor,
        builder: (context, resultado) {
          if (resultado.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final provedor = resultado.data;
          return ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            children: [
              Text('Fale com o seu provedor', style: tema.textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(
                'Por segurança, só o provedor pode gerar uma nova senha temporária. '
                'Com ela, você cria a sua senha no primeiro acesso.',
                style: tema.textTheme.bodyLarge?.copyWith(color: tema.colorScheme.onSurfaceVariant, height: 1.5),
              ),
              if (provedor != null) ...[
                const SizedBox(height: 24),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(provedor.nome, style: tema.textTheme.titleSmall),
                        if (provedor.telefone != null) ...[
                          const SizedBox(height: 4),
                          SelectableText(
                            provedor.telefone!,
                            style: tema.textTheme.headlineSmall?.copyWith(color: tema.colorScheme.primary),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
