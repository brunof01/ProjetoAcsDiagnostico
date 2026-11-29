// "Esqueci a senha": orienta o cliente a falar com o provedor e mostra o telefone de suporte, se cadastrado.

import 'package:flutter/material.dart';

import '../componentes/estrutura_orbita.dart';
import '../core/conta.dart';
import '../tema.dart';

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
    final cores = CoresAcs.de(context);
    return EstruturaOrbita(
      voltar: true,
      sobretitulo: 'Esqueci a senha',
      titulo: 'Fale com o seu provedor',
      corpo: FutureBuilder(
        future: _provedor,
        builder: (context, resultado) {
          if (resultado.connectionState != ConnectionState.done) {
            return const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final provedor = resultado.data;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Por segurança, só o provedor pode gerar uma nova senha temporária. '
                'Com ela, você cria a sua senha no primeiro acesso.',
                style: tema.textTheme.bodyLarge?.copyWith(color: tema.colorScheme.onSurfaceVariant, height: 1.5),
              ),
              if (provedor != null) ...[
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: cores.campo, borderRadius: BorderRadius.circular(22)),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: corLaranja, width: 2.5),
                        ),
                        child: Icon(Icons.call_outlined, color: cores.laranjaTexto),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              provedor.nome,
                              style: tema.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            if (provedor.telefone != null) ...[
                              const SizedBox(height: 4),
                              SelectableText(
                                provedor.telefone!,
                                style: tema.textTheme.titleLarge?.copyWith(color: cores.laranjaTexto),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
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
