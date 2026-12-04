// Tela inicial do cliente logado: saudação e as ações disponíveis.

import 'package:flutter/material.dart';

import '../componentes/estrutura_orbita.dart';
import '../core/conta.dart';
import '../tema.dart';
import 'codigo.dart';
import 'termo_de_uso.dart';
import 'teste_rapido.dart';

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
    return EstruturaOrbita(
      alturaTopo: 260,
      sobretitulo: 'ACS Diagnóstico',
      titulo: 'Olá, ${nome.split(' ').first}',
      acoes: [
        BotaoNoTopo(icone: Icons.logout_rounded, dica: 'Sair', aoTocar: () => _confirmarSaida(context)),
      ],
      corpo: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CartaoAcao(
            icone: Icons.wifi_rounded,
            titulo: 'Diagnóstico com código',
            descricao: 'Use quando o atendente do seu provedor passar um código de 6 dígitos.',
            aoTocar: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const TelaCodigo()),
            ),
          ),
          const Divider(height: 40),
          _CartaoAcao(
            icone: Icons.speed_rounded,
            titulo: 'Teste rápido de velocidade',
            descricao: 'Mede a velocidade da sua internet agora. O resultado fica só no seu celular.',
            principal: false,
            aoTocar: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const TelaTesteRapido()),
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: TextButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const TelaTermoDeUso()),
              ),
              icon: const Icon(Icons.description_outlined),
              label: const Text('Termo de uso'),
            ),
          ),
        ],
      ),
    );
  }
}

class _CartaoAcao extends StatelessWidget {
  const _CartaoAcao({
    required this.icone,
    required this.titulo,
    required this.descricao,
    required this.aoTocar,
    this.principal = true,
  });

  final IconData icone;
  final String titulo;
  final String descricao;
  final VoidCallback aoTocar;

  /// Botão laranja cheio na ação principal; nas outras, só o contorno.
  final bool principal;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cores = CoresAcs.de(context);
    return InkWell(
      onTap: aoTocar,
      borderRadius: BorderRadius.circular(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: corLaranja, width: 3)),
                child: Icon(icone, color: cores.laranjaTexto),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo, style: tema.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      descricao,
                      style: tema.textTheme.bodyMedium?.copyWith(color: tema.colorScheme.onSurfaceVariant, height: 1.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ExcludeSemantics(
            child: Container(
              height: 52,
              decoration: ShapeDecoration(
                color: principal ? corLaranja : null,
                shape: StadiumBorder(side: principal ? BorderSide.none : const BorderSide(color: corLaranja, width: 2)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Começar',
                    style: TextStyle(
                      color: principal ? corMarinho : cores.laranjaTexto,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.arrow_forward_rounded, color: principal ? corMarinho : cores.laranjaTexto, size: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
