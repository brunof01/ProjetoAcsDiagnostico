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
      appBar: AppBar(title: const Text('Esqueci a senha')),
      body: FutureBuilder(
        future: _provedor,
        builder: (context, resultado) {
          if (resultado.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final provedor = resultado.data;
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text('Fale com o seu provedor', style: tema.textTheme.titleLarge),
              const SizedBox(height: 12),
              const Text(
                'Por segurança, só o provedor pode gerar uma nova senha temporária. '
                'Com ela, você cria a sua senha no primeiro acesso.',
              ),
              if (provedor != null) ...[
                const SizedBox(height: 24),
                Text(provedor.nome, style: tema.textTheme.titleMedium),
                if (provedor.telefone != null) SelectableText(provedor.telefone!, style: tema.textTheme.headlineSmall),
              ],
            ],
          );
        },
      ),
    );
  }
}
