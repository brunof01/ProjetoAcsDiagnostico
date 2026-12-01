// Diagnóstico com código: o cliente digita o código de 6 dígitos que o atendente passou.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../componentes/aviso.dart';
import '../componentes/botao_carregando.dart';
import '../componentes/campo_codigo.dart';
import '../componentes/estrutura_orbita.dart';
import '../core/conta.dart';
import '../core/diagnostico.dart';
import 'inicio_diagnostico.dart';

final _codigoNoTexto = RegExp(r'(?<!\d)(\d{3})[\s.-]?(\d{3})(?!\d)');

String? codigoDoTexto(String texto) {
  final achado = _codigoNoTexto.firstMatch(texto);
  return achado == null ? null : '${achado[1]}${achado[2]}';
}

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

  Future<void> _colar() async {
    final copiado = await Clipboard.getData(Clipboard.kTextPlain);
    final codigo = codigoDoTexto(copiado?.text ?? '');
    if (!mounted) return;
    setState(() {
      if (codigo == null) {
        _erro = 'O texto copiado não tem um código de 6 dígitos.';
      } else {
        _erro = null;
        _codigo.value = TextEditingValue(text: codigo, selection: TextSelection.collapsed(offset: codigo.length));
      }
    });
  }

  Future<void> _continuar() async {
    setState(() {
      _erro = null;
      _enviando = true;
    });
    try {
      final sessao = await resgatarCodigo(_codigo.text);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => TelaInicioDiagnostico(sessaoId: sessao.sessaoId, testes: sessao.testes),
        ),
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
    return EstruturaOrbita(
      voltar: true,
      sobretitulo: 'Diagnóstico com código',
      titulo: 'Conectar à sessão de suporte',
      rodape: SizedBox(
        width: double.infinity,
        child: BotaoCarregando(
          rotulo: 'Conectar',
          aoTocar: _podeContinuar ? _continuar : null,
          carregando: _enviando,
        ),
      ),
      corpo: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Digite o código de 6 dígitos que o atendente do seu provedor passou.',
            style: tema.textTheme.bodyLarge?.copyWith(color: tema.colorScheme.onSurfaceVariant, height: 1.5),
          ),
          const SizedBox(height: 22),
          CampoCodigo(
            controlador: _codigo,
            erro: _erro != null,
            aoMudar: (_) => setState(() => _erro = null),
            aoConcluir: () {
              if (_podeContinuar) _continuar();
            },
          ),
          const SizedBox(height: 10),
          Center(
            child: TextButton.icon(
              onPressed: _enviando ? null : _colar,
              icon: const Icon(Icons.content_paste_rounded),
              label: const Text('Colar código'),
            ),
          ),
          if (_erro != null) ...[
            const SizedBox(height: 12),
            Aviso(_erro!),
          ],
          const SizedBox(height: 16),
          const Aviso(
            'O atendente passa o código por telefone ou chat. Ele vale por 10 minutos.',
            tipo: TipoAviso.dica,
          ),
        ],
      ),
    );
  }
}
