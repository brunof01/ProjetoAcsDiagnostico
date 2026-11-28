// Execução do diagnóstico: mostra o andamento de cada teste e, no fim, que o provedor recebeu os resultados.

import 'package:flutter/material.dart';

import '../componentes/aviso.dart';
import '../contrato/resultado.dart';
import '../core/conta.dart';
import '../core/diagnostico.dart';
import '../core/tela_acesa.dart';
import '../tema.dart';
import '../testes/orquestrador.dart';

const _falhaInesperada = 'Não foi possível concluir o diagnóstico. Peça um novo código ao atendente.';

class TelaExecucaoDiagnostico extends StatefulWidget {
  const TelaExecucaoDiagnostico({
    super.key,
    required this.sessaoId,
    required this.testes,
    this.enviar = enviarResultado,
    this.finalizar = finalizarDiagnostico,
  });

  final String sessaoId;
  final List<Teste> testes;
  final Future<void> Function(String sessaoId, ResultadoTeste resultado) enviar;
  final Future<void> Function(String sessaoId) finalizar;

  @override
  State<TelaExecucaoDiagnostico> createState() => _TelaExecucaoDiagnosticoState();
}

class _TelaExecucaoDiagnosticoState extends State<TelaExecucaoDiagnostico> {
  late final List<EstadoTeste> _estados = List.filled(widget.testes.length, EstadoTeste.aguardando);
  bool _concluido = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    manterTelaAcesa(true);
    _executar();
  }

  @override
  void dispose() {
    manterTelaAcesa(false);
    super.dispose();
  }

  Future<void> _executar() async {
    String? erro;
    try {
      await executarTestes(
        widget.testes,
        enviar: (resultado) => widget.enviar(widget.sessaoId, resultado),
        finalizar: () => widget.finalizar(widget.sessaoId),
        aoMudar: (indice, estado) {
          if (mounted) setState(() => _estados[indice] = estado);
        },
      );
    } on FalhaConta catch (falha) {
      erro = falha.mensagem;
    } catch (_) {
      erro = _falhaInesperada;
    }
    manterTelaAcesa(false);
    if (mounted) {
      setState(() {
        _concluido = erro == null;
        _erro = erro;
        final interrompido = _estados.indexOf(EstadoTeste.executando);
        if (interrompido >= 0) _estados[interrompido] = EstadoTeste.falhou;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _concluido || _erro != null,
      child: Scaffold(body: SafeArea(child: _concluido ? const _Concluido() : _andamento(Theme.of(context)))),
    );
  }

  Widget _andamento(ThemeData tema) {
    final feitos = _estados.where((estado) => estado == EstadoTeste.concluido || estado == EstadoTeste.falhou).length;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                _erro == null ? 'Testando sua conexão' : 'Diagnóstico interrompido',
                style: tema.textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              if (_erro == null)
                Text(
                  'Não feche o app até terminar.',
                  style: tema.textTheme.bodyLarge?.copyWith(color: tema.colorScheme.onSurfaceVariant),
                )
              else
                Aviso(_erro!),
              const SizedBox(height: 24),
              LinearProgressIndicator(
                value: _estados.isEmpty ? 0 : feitos / _estados.length,
                borderRadius: BorderRadius.circular(4),
                semanticsLabel: 'Andamento do diagnóstico',
              ),
              if (widget.testes.isNotEmpty) ...[
                const SizedBox(height: 24),
                Card(
                  child: Column(
                    children: [
                      for (final (indice, teste) in widget.testes.indexed) ...[
                        if (indice > 0) const Divider(height: 1, indent: 56),
                        _Linha(rotulo: teste.rotulo, estado: _estados[indice]),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        if (_erro != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Voltar ao início')),
            ),
          ),
      ],
    );
  }
}

class _Linha extends StatelessWidget {
  const _Linha({required this.rotulo, required this.estado});

  final String rotulo;
  final EstadoTeste estado;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cores = CoresAcs.de(context);
    final (icone, situacao) = switch (estado) {
      EstadoTeste.aguardando => (Icon(Icons.radio_button_unchecked, color: tema.colorScheme.outline), 'Aguardando'),
      EstadoTeste.executando => (
        const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.5)),
        'Testando',
      ),
      EstadoTeste.concluido => (Icon(Icons.check_circle_rounded, color: cores.sucesso.cor), 'Concluído'),
      EstadoTeste.falhou => (Icon(Icons.error_outline_rounded, color: cores.alerta.cor), 'Não foi possível'),
    };
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          SizedBox.square(dimension: 24, child: Center(child: icone)),
          const SizedBox(width: 16),
          Expanded(child: Text(rotulo, style: tema.textTheme.bodyLarge)),
          const SizedBox(width: 12),
          Text(situacao, style: tema.textTheme.bodySmall?.copyWith(color: tema.colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _Concluido extends StatelessWidget {
  const _Concluido();

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(Icons.check_circle_outline_rounded, size: 64, color: CoresAcs.de(context).sucesso.cor),
            const SizedBox(height: 24),
            Text('Diagnóstico concluído', textAlign: TextAlign.center, style: tema.textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(
              'O seu provedor já recebeu os resultados.',
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyLarge?.copyWith(color: tema.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 32),
            FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Voltar ao início')),
          ],
        ),
      ),
    );
  }
}
