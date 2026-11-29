// Início do diagnóstico: diz o que será medido e para quem vai, e o cliente confirma tocando em Iniciar.

import 'package:flutter/material.dart';

import '../componentes/aviso.dart';
import '../componentes/botao_carregando.dart';
import '../core/conta.dart';
import '../core/diagnostico.dart';
import '../core/localizacao.dart';
import '../testes/conexao.dart';
import '../testes/orquestrador.dart';
import '../testes/velocidade.dart';
import 'execucao_diagnostico.dart';

class TelaInicioDiagnostico extends StatefulWidget {
  const TelaInicioDiagnostico({
    super.key,
    required this.sessaoId,
    required this.testes,
    this.emDadosMoveis = usandoDadosMoveis,
    this.vaiPedirLocalizacao = localizacaoVaiSerPedida,
  });

  final String sessaoId;
  final List<String> testes;
  final Future<bool> Function() emDadosMoveis;
  final Future<bool> Function() vaiPedirLocalizacao;

  @override
  State<TelaInicioDiagnostico> createState() => _TelaInicioDiagnosticoState();
}

class _TelaInicioDiagnosticoState extends State<TelaInicioDiagnostico> {
  bool _iniciando = false;
  bool _avisarLocalizacao = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    if (precisaDeLocalizacao(widget.testes)) _verificarLocalizacao();
  }

  Future<void> _verificarLocalizacao() async {
    final vaiPedir = await widget.vaiPedirLocalizacao();
    if (mounted && vaiPedir) setState(() => _avisarLocalizacao = true);
  }

  Future<void> _iniciar() async {
    var dadosMoveis = UsoDadosMoveis.semRedeMovel;
    if (precisaConfirmarDadosMoveis(widget.testes) && await widget.emDadosMoveis()) {
      if (!mounted) return;
      final fazer = await showDialog<bool>(context: context, builder: (_) => const _AvisoDadosMoveis());
      if (fazer == null) return;
      dadosMoveis = fazer ? UsoDadosMoveis.confirmado : UsoDadosMoveis.recusado;
    }
    if (!mounted) return;
    setState(() {
      _iniciando = true;
      _erro = null;
    });
    try {
      if (precisaDeLocalizacao(widget.testes)) await pedirLocalizacao();
      await iniciarDiagnostico(widget.sessaoId);
      if (!mounted) return;
      final testes = testesDaSessao(widget.testes, dadosMoveis: dadosMoveis);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => TelaExecucaoDiagnostico(sessaoId: widget.sessaoId, testes: testes)),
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
                    Card(
                      child: Column(
                        children: [
                          const _Item(
                            icone: Icons.wifi,
                            texto: 'O app vai medir a sua conexão (Wi-Fi, internet e velocidade) e enviar os resultados '
                                'ao atendente do seu provedor.',
                          ),
                          const Divider(height: 1, indent: 56),
                          const _Item(
                            icone: Icons.timer_outlined,
                            texto: 'Leva cerca de 1 minuto. Não feche o app até terminar.',
                          ),
                          const Divider(height: 1, indent: 56),
                          const _Item(icone: Icons.data_usage, texto: 'O teste de velocidade consome dados de internet.'),
                          if (_avisarLocalizacao) ...const [
                            Divider(height: 1, indent: 56),
                            _Item(
                              icone: Icons.location_on_outlined,
                              texto: 'Para mostrar o nome da sua rede Wi-Fi e as redes ao redor, o Android vai pedir '
                                  'acesso à localização. O app não usa o GPS e não guarda o nome das redes dos vizinhos. '
                                  'Se você não permitir, o diagnóstico continua sem esses dados.',
                            ),
                          ],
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

class _AvisoDadosMoveis extends StatelessWidget {
  const _AvisoDadosMoveis();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Você está usando dados móveis'),
      content: const Text(
        'O teste de velocidade pode gastar algumas centenas de MB do seu plano. Os outros testes gastam muito pouco.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Pular velocidade')),
        FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Fazer o teste')),
      ],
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
