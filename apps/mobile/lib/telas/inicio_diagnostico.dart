// Início do diagnóstico: diz o que será medido e para quem vai, e o cliente confirma tocando em Iniciar.

import 'package:flutter/material.dart';

import '../core/conta.dart';
import '../core/diagnostico.dart';

enum _Etapa { pronto, executando, concluido }

class TelaInicioDiagnostico extends StatefulWidget {
  const TelaInicioDiagnostico({super.key, required this.sessaoId});

  final String sessaoId;

  @override
  State<TelaInicioDiagnostico> createState() => _TelaInicioDiagnosticoState();
}

class _TelaInicioDiagnosticoState extends State<TelaInicioDiagnostico> {
  _Etapa _etapa = _Etapa.pronto;
  String? _erro;

  Future<void> _iniciar() async {
    setState(() {
      _etapa = _Etapa.executando;
      _erro = null;
    });
    try {
      await iniciarDiagnostico(widget.sessaoId);
      await finalizarDiagnostico(widget.sessaoId);
      if (mounted) setState(() => _etapa = _Etapa.concluido);
    } on FalhaConta catch (falha) {
      if (mounted) {
        setState(() {
          _etapa = _Etapa.pronto;
          _erro = falha.mensagem;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return PopScope(
      canPop: _etapa != _Etapa.executando,
      child: Scaffold(
        appBar: AppBar(title: const Text('Diagnóstico')),
        body: _etapa == _Etapa.concluido ? _concluido(tema) : _pronto(tema),
      ),
    );
  }

  Widget _pronto(ThemeData tema) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text('Pronto para começar', style: tema.textTheme.titleLarge),
        const SizedBox(height: 8),
        const ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.wifi),
          title: Text('O app vai medir a sua conexão (Wi-Fi, internet e velocidade) e enviar os resultados ao atendente do seu provedor.'),
        ),
        const ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.timer_outlined),
          title: Text('Leva cerca de 1 minuto. Não feche o app até terminar.'),
        ),
        const ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.data_usage),
          title: Text('O teste de velocidade consome dados de internet.'),
        ),
        if (_erro != null) ...[
          const SizedBox(height: 8),
          Text(_erro!, style: TextStyle(color: tema.colorScheme.error)),
        ],
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _etapa == _Etapa.executando ? null : _iniciar,
          child: _etapa == _Etapa.executando
              ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Iniciar'),
        ),
      ],
    );
  }

  Widget _concluido(ThemeData tema) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle, size: 64, color: tema.colorScheme.primary),
            const SizedBox(height: 16),
            Text('Diagnóstico concluído', style: tema.textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text('O atendente já foi avisado.', textAlign: TextAlign.center),
            const SizedBox(height: 24),
            FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Voltar ao início')),
          ],
        ),
      ),
    );
  }
}
