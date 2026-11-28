// Início do diagnóstico: diz o que será medido e para quem vai, e o cliente confirma tocando em Iniciar.

import 'package:flutter/material.dart';

import '../componentes/aviso.dart';
import '../componentes/botao_carregando.dart';
import '../core/conta.dart';
import '../core/diagnostico.dart';
import '../testes/orquestrador.dart';
import 'execucao_diagnostico.dart';

class TelaInicioDiagnostico extends StatefulWidget {
  const TelaInicioDiagnostico({super.key, required this.sessaoId, required this.testes});

  final String sessaoId;
  final List<String> testes;

  @override
  State<TelaInicioDiagnostico> createState() => _TelaInicioDiagnosticoState();
}

class _TelaInicioDiagnosticoState extends State<TelaInicioDiagnostico> {
  bool _iniciando = false;
  String? _erro;

  Future<void> _iniciar() async {
    setState(() {
      _iniciando = true;
      _erro = null;
    });
    try {
      await iniciarDiagnostico(widget.sessaoId);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => TelaExecucaoDiagnostico(sessaoId: widget.sessaoId, testes: testesDaSessao(widget.testes)),
        ),
      );
    } on FalhaConta catch (falha) {
      if (mounted) {
        setState(() {
          _iniciando = false;
          _erro = falha.mensagem;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return PopScope(
      canPop: !_iniciando,
      child: Scaffold(
        appBar: AppBar(),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  children: [
                    Text('Pronto para começar', style: tema.textTheme.headlineSmall),
                    const SizedBox(height: 16),
                    const Card(
                      child: Column(
                        children: [
                          _Item(
                            icone: Icons.wifi,
                            texto: 'O app vai medir a sua conexão (Wi-Fi, internet e velocidade) e enviar os resultados '
                                'ao atendente do seu provedor.',
                          ),
                          Divider(height: 1, indent: 56),
                          _Item(
                            icone: Icons.timer_outlined,
                            texto: 'Leva cerca de 1 minuto. Não feche o app até terminar.',
                          ),
                          Divider(height: 1, indent: 56),
                          _Item(icone: Icons.data_usage, texto: 'O teste de velocidade consome dados de internet.'),
                        ],
                      ),
                    ),
                    if (_erro != null) ...[
                      const SizedBox(height: 16),
                      Aviso(_erro!),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: SizedBox(
                  width: double.infinity,
                  child: BotaoCarregando(rotulo: 'Iniciar', aoTocar: _iniciar, carregando: _iniciando),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.icone, required this.texto});

  final IconData icone;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(icone, size: 24, color: tema.colorScheme.onSurfaceVariant),
          const SizedBox(width: 16),
          Expanded(child: Text(texto, style: tema.textTheme.bodyMedium?.copyWith(height: 1.5))),
        ],
      ),
    );
  }
}
