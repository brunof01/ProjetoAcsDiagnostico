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
      child: _concluido ? const _Concluido() : _andamento(Theme.of(context)),
    );
  }

  Widget _andamento(ThemeData tema) {
    final feitos = _estados.where((estado) => estado == EstadoTeste.concluido || estado == EstadoTeste.falhou).length;
    final total = _estados.length;
    return EstruturaOrbita(
      alturaTopo: 250,
      destaque: Row(
        children: [
          SizedBox.square(
            dimension: 100,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.square(
                  dimension: 100,
                  child: CircularProgressIndicator(
                    value: total == 0 ? 0 : feitos / total,
                    strokeWidth: 7,
                    strokeCap: StrokeCap.round,
                    color: _erro == null ? corTurquesaClaro : const Color(0xFFFFB36B),
                    backgroundColor: const Color(0x1FFFFFFF),
                    semanticsLabel: 'Andamento do diagnóstico',
                  ),
                ),
                ExcludeSemantics(
                  child: Text(
                    '$feitos/$total',
                    style: tema.textTheme.headlineSmall?.copyWith(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _erro == null ? 'Testando sua conexão' : 'Diagnóstico interrompido',
                  style: tema.textTheme.headlineSmall?.copyWith(color: Colors.white, height: 1.15),
                ),
                if (_erro == null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Não feche o app até terminar.',
                    style: tema.textTheme.bodyMedium?.copyWith(color: corTextoNoTopo),
                  ),
                ],
              ],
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
            _Linha(rotulo: teste.rotulo, estado: _estados[indice]),
        ],
      ),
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
    final destacada = estado == EstadoTeste.executando || estado == EstadoTeste.falhou;
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: destacada ? cores.alerta.fundo : null,
        borderRadius: BorderRadius.circular(16),
      ),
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
