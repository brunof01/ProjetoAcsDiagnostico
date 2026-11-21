// Diagnóstico com código: o cliente digita o código de 6 dígitos que o atendente passou.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/conta.dart';
import '../core/diagnostico.dart';
import 'inicio_diagnostico.dart';

class TelaCodigo extends StatefulWidget {
  const TelaCodigo({super.key});

  @override
  State<TelaCodigo> createState() => _TelaCodigoState();
}

class _TelaCodigoState extends State<TelaCodigo> {
  final _codigo = TextEditingController();
  bool _enviando = false;
  String? _erro;

  bool get _podeContinuar => _codigo.text.length == 6 && !_enviando;

  @override
  void dispose() {
    _codigo.dispose();
    super.dispose();
  }

  Future<void> _continuar() async {
    setState(() {
      _erro = null;
      _enviando = true;
    });
    try {
      final sessaoId = await resgatarCodigo(_codigo.text);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => TelaInicioDiagnostico(sessaoId: sessaoId)),
      );
    } on FalhaConta catch (falha) {
      if (mounted) {
        setState(() => _erro = falha.mensagem);
        _codigo.clear();
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Diagnóstico com código')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text('Digite o código de 6 dígitos que o atendente do seu provedor passou.'),
          const SizedBox(height: 24),
          TextField(
            controller: _codigo,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
            textAlign: TextAlign.center,
            style: tema.textTheme.headlineMedium?.copyWith(letterSpacing: 12),
            decoration: const InputDecoration(border: OutlineInputBorder(), hintText: '000000'),
            textInputAction: TextInputAction.done,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) {
              if (_podeContinuar) _continuar();
            },
          ),
          if (_erro != null) ...[
            const SizedBox(height: 16),
            Text(_erro!, style: TextStyle(color: tema.colorScheme.error)),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _podeContinuar ? _continuar : null,
            child: _enviando
                ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Continuar'),
          ),
        ],
      ),
    );
  }
}
