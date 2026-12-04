// Termo de uso para consulta, aberto pela tela inicial; o aceite acontece só no primeiro acesso.

import 'package:flutter/material.dart';

import '../componentes/estrutura_orbita.dart';
import '../componentes/texto_termo.dart';

class TelaTermoDeUso extends StatelessWidget {
  const TelaTermoDeUso({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return EstruturaOrbita(
      voltar: true,
      alturaTopo: 190,
      sobretitulo: 'ACS Diagnóstico',
      titulo: 'Termo de uso',
      corpo: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Você aceitou este termo no seu primeiro acesso.',
            style: tema.textTheme.bodyMedium?.copyWith(color: tema.colorScheme.onSurfaceVariant, height: 1.5),
          ),
          const SizedBox(height: 14),
          const TextoTermo(),
        ],
      ),
    );
  }
}
