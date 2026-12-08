// Estrutura das telas: topo em degradê azul e turquesa com as órbitas e um cartão por cima com o conteúdo e, se houver, o botão de baixo.

import 'package:flutter/material.dart';

import '../core/aparencia.dart';
import '../tema.dart';

class EstruturaOrbita extends StatelessWidget {
  const EstruturaOrbita({
    super.key,
    required this.corpo,
    this.titulo,
    this.sobretitulo,
    this.destaque,
    this.voltar = false,
    this.acoes = const [],
    this.rodape,
    this.alturaTopo = 250,
    this.cartaoAteOFim = true,
  });

  final Widget corpo;

  final String? titulo;

  /// Linha pequena acima do título.
  final String? sobretitulo;

  /// Desenho no lugar do título (marca, anel de andamento, ícone).
  final Widget? destaque;

  final bool voltar;

  /// Botões à direita do topo, depois do botão de tema.
  final List<Widget> acoes;

  /// Fica fixo no fim do cartão (botão principal).
  final Widget? rodape;

  final double alturaTopo;

  /// Se falso, o cartão tem só a altura do conteúdo.
  final bool cartaoAteOFim;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final topoSeguro = MediaQuery.paddingOf(context).top;
    final alturaTotal = alturaTopo + topoSeguro;

    final cartao = Material(
      color: tema.colorScheme.surface,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: cartaoAteOFim ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (cartaoAteOFim)
            Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(22), child: corpo))
          else
            Padding(padding: const EdgeInsets.all(22), child: corpo),
          if (rodape != null) Padding(padding: const EdgeInsets.fromLTRB(22, 0, 22, 22), child: rodape),
        ],
      ),
    );

    return Scaffold(
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: alturaTotal,
            child: Container(
              decoration: const BoxDecoration(gradient: degradeTopo),
              child: Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  const Orbitas(),
                  Padding(
                    padding: EdgeInsets.fromLTRB(14, topoSeguro + 8, 14, 46),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (voltar)
                              BotaoNoTopo(
                                icone: Icons.arrow_back_rounded,
                                dica: 'Voltar',
                                aoTocar: () => Navigator.of(context).maybePop(),
                              ),
                            const Spacer(),
                            const BotaoTema(),
                            for (final acao in acoes) ...[const SizedBox(width: 8), acao],
                          ],
                        ),
                        const Spacer(),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: destaque ?? _Titulos(titulo: titulo, sobretitulo: sobretitulo),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: alturaTotal - 30,
            left: 16,
            right: 16,
            bottom: cartaoAteOFim ? 16 + MediaQuery.paddingOf(context).bottom : null,
            child: cartao,
          ),
        ],
      ),
    );
  }
}

class _Titulos extends StatelessWidget {
  const _Titulos({this.titulo, this.sobretitulo});

  final String? titulo;
  final String? sobretitulo;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (sobretitulo != null) ...[
          Text(sobretitulo!, style: textos.bodyMedium?.copyWith(color: corTextoNoTopo)),
          const SizedBox(height: 6),
        ],
        if (titulo != null) Text(titulo!, style: textos.headlineMedium?.copyWith(color: Colors.white, height: 1.15)),
      ],
    );
  }
}

/// Anéis decorativos do topo.
class Orbitas extends StatelessWidget {
  const Orbitas({super.key});

  @override
  Widget build(BuildContext context) {
    return const ExcludeSemantics(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(right: -120, top: -90, child: _Anel(tamanho: 290, cor: Color(0x24FFFFFF))),
          Positioned(right: -64, top: -34, child: _Anel(tamanho: 180, cor: Color(0x995EE6D6))),
          Positioned(
            right: 112,
            top: 56,
            child: SizedBox.square(
              dimension: 10,
              child: DecoratedBox(decoration: BoxDecoration(color: corTurquesaClaro, shape: BoxShape.circle)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Anel extends StatelessWidget {
  const _Anel({required this.tamanho, required this.cor});

  final double tamanho;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamanho,
      height: tamanho,
      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: cor)),
    );
  }
}

/// Botão redondo e translúcido usado no topo.
class BotaoNoTopo extends StatelessWidget {
  const BotaoNoTopo({
    super.key,
    required this.icone,
    required this.dica,
    required this.aoTocar,
    this.cor = Colors.white,
  });

  final IconData icone;
  final String dica;
  final VoidCallback aoTocar;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: dica,
      onPressed: aoTocar,
      icon: Icon(icone, color: cor),
      style: IconButton.styleFrom(backgroundColor: const Color(0x1FFFFFFF), fixedSize: const Size(46, 46)),
    );
  }
}

/// Sol no tema claro e lua no escuro; um toque troca e a escolha fica guardada no aparelho.
class BotaoTema extends StatelessWidget {
  const BotaoTema({super.key});

  @override
  Widget build(BuildContext context) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return BotaoNoTopo(
      icone: escuro ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
      dica: escuro ? 'Usar tema claro' : 'Usar tema escuro',
      cor: corTurquesaClaro,
      aoTocar: () => escolherAparencia(escuro ? ThemeMode.light : ThemeMode.dark),
    );
  }
}

/// Círculo de destaque com anéis em volta, usado nas telas de aviso e de início do diagnóstico.
class SimboloOrbita extends StatelessWidget {
  const SimboloOrbita({super.key, required this.icone, this.corIcone = corTopo, this.corFundo = corTurquesaClaro});

  final IconData icone;
  final Color corIcone;
  final Color corFundo;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Center(
        child: Container(
          width: 176,
          height: 176,
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0x24FFFFFF))),
          alignment: Alignment.center,
          child: Container(
            width: 122,
            height: 122,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: corFundo.withValues(alpha: 0.6)),
            ),
            alignment: Alignment.center,
            child: Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(color: corFundo, shape: BoxShape.circle),
              child: Icon(icone, size: 34, color: corIcone),
            ),
          ),
        ),
      ),
    );
  }
}
