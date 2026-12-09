// Execução do diagnóstico: mostra o andamento de cada teste e, no fim, que o provedor recebeu os resultados.

import 'package:flutter/material.dart';

import '../componentes/aviso.dart';
import '../componentes/estrutura_orbita.dart';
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
  late final List<GlobalKey> _linhas = List.generate(widget.testes.length, (_) => GlobalKey());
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
          if (!mounted) return;
          setState(() => _estados[indice] = estado);
          if (estado == EstadoTeste.executando) _mostrarLinha(indice);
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

  void _mostrarLinha(int indice) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final linha = _linhas[indice].currentContext;
      if (linha == null || !linha.mounted) return;
      Scrollable.ensureVisible(linha, alignment: 0.4, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _concluido || _erro != null,
      child: _concluido ? const _Concluido() : _andamento(Theme.of(context)),
    );
  }

  Widget _andamento(ThemeData tema) {
    final feitos = _estados.where((estado) => estado == EstadoTeste.concluido || estado == EstadoTeste.falhou).length;
    final total = _estados.length;
    final estiloDoTopo = tema.textTheme.bodyMedium?.copyWith(color: corTextoNoTopo);
    return EstruturaOrbita(
      titulo: _erro == null ? 'Testando sua conexão' : 'Diagnóstico interrompido',
      alturaTopo: 158,
      abaixoDoTitulo: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  _erro == null ? 'Não feche o app até terminar.' : 'Os testes pararam antes do fim.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: estiloDoTopo,
                ),
              ),
              const SizedBox(width: 12),
              ExcludeSemantics(child: Text('$feitos de $total', style: estiloDoTopo?.copyWith(fontWeight: FontWeight.w700))),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : feitos / total,
              minHeight: 6,
              color: _erro == null ? corTurquesaClaro : const Color(0xFFFFB36B),
              backgroundColor: const Color(0x2EFFFFFF),
              semanticsLabel: 'Andamento do diagnóstico',
            ),
          ),
        ],
      ),
      rodape: _erro == null
          ? null
          : SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Voltar ao início')),
            ),
      corpo: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_erro != null) ...[
            Aviso(_erro!),
            const SizedBox(height: 14),
          ],
          for (final (indice, teste) in widget.testes.indexed)
            _Linha(key: _linhas[indice], rotulo: teste.rotulo, estado: _estados[indice]),
        ],
      ),
    );
  }
}

class _Linha extends StatelessWidget {
  const _Linha({super.key, required this.rotulo, required this.estado});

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
    final destacada = estado == EstadoTeste.executando || estado == EstadoTeste.falhou;
    final fundo = switch (estado) {
      EstadoTeste.executando => corAzul.withValues(alpha: 0.12),
      EstadoTeste.falhou => cores.alerta.fundo,
      _ => null,
    };
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.only(bottom: 2),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: fundo, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          SizedBox.square(dimension: 24, child: Center(child: icone)),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              rotulo,
              style: tema.textTheme.bodyLarge?.copyWith(fontWeight: destacada ? FontWeight.w700 : null),
            ),
          ),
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
    return Scaffold(
      backgroundColor: corTopo,
      body: Stack(
        children: [
          const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: degradeTopo))),
          const Orbitas(),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(14, 8, 14, 0),
                  child: Align(alignment: Alignment.centerRight, child: BotaoTema()),
                ),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        children: [
                          const SimboloOrbita(icone: Icons.check_rounded),
                          const SizedBox(height: 24),
                          Text(
                            'Diagnóstico concluído',
                            textAlign: TextAlign.center,
                            style: tema.textTheme.headlineMedium?.copyWith(color: Colors.white),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'O seu provedor já recebeu os resultados.',
                            textAlign: TextAlign.center,
                            style: tema.textTheme.bodyLarge?.copyWith(color: corTextoNoTopo),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(color: tema.colorScheme.surface, borderRadius: BorderRadius.circular(28)),
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Voltar ao início'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
