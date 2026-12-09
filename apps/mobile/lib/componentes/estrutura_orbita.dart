// Estrutura das telas: topo em degradê azul e turquesa com as órbitas, que recolhe com o teclado aberto, e um cartão por cima com o conteúdo e, se houver, o botão de baixo; a primeira tela do app faz a animação de abertura.

import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../core/aparencia.dart';
import '../tema.dart';
import 'abertura.dart';
import 'logo.dart';

/// Onde a marca (o quadrado com o Wi-Fi e o nome do app) aparece no topo.
enum MarcaNoTopo { nenhuma, linha, titulo }

const _alturaTopo = 124.0;

/// Topo mais alto quando a marca ocupa o lugar do título (login), com a marca centralizada entre os botões e o cartão.
const _alturaComMarca = 188.0;
const _topoDaMarca =
    (_topoDaLinha + _alturaDaLinha + _alturaComMarca - _sobreposicao - _tamanhoDaMarcaNoTitulo) / 2;
const _alturaRecolhida = 80.0;
const _alturaDaLinha = 46.0;
const _topoDaLinha = 8.0;
const _topoDoTitulo = 60.0;
const _sobreposicao = 16.0;
const _tamanhoDaMarcaNoTitulo = 40.0;
const _tamanhoDaMarcaNaLinha = 32.0;
const _recolher = Duration(milliseconds: 220);
const _esperaDaAbertura = Duration(milliseconds: 700);
const _duracaoDaAbertura = Duration(milliseconds: 1100);

/// Trecho da animação de abertura que vem depois da espera com o ícone parado no centro.
final _depoisDaEspera = Interval(
  _esperaDaAbertura.inMilliseconds / (_esperaDaAbertura + _duracaoDaAbertura).inMilliseconds,
  1,
);

class EstruturaOrbita extends StatefulWidget {
  const EstruturaOrbita({
    super.key,
    required this.corpo,
    this.titulo,
    this.sobretitulo,
    this.marca = MarcaNoTopo.nenhuma,
    this.abaixoDoTitulo,
    this.alturaTopo,
    this.voltar = false,
    this.acoes = const [],
    this.rodape,
  });

  final Widget corpo;

  /// Título grande do topo; com o teclado aberto, passa para a linha dos botões.
  final String? titulo;

  /// Texto pequeno na linha dos botões; some com o teclado aberto.
  final String? sobretitulo;

  final MarcaNoTopo marca;

  /// Fica embaixo do título (andamento do diagnóstico).
  final Widget? abaixoDoTitulo;

  /// Altura do topo abaixo da barra de status, quando o que vai embaixo do título pede mais espaço.
  final double? alturaTopo;

  final bool voltar;

  /// Botões à direita do topo, depois do botão de tema.
  final List<Widget> acoes;

  /// Fica fixo no fim do cartão (botão principal).
  final Widget? rodape;

  @override
  State<EstruturaOrbita> createState() => _EstruturaOrbitaState();
}

class _EstruturaOrbitaState extends State<EstruturaOrbita> with SingleTickerProviderStateMixin {
  AnimationController? _abertura;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!aberturaPendente) return;
    aberturaPendente = false;
    if (MediaQuery.disableAnimationsOf(context)) return;
    _abertura = AnimationController(vsync: this, duration: _esperaDaAbertura + _duracaoDaAbertura)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) setState(() {});
      })
      ..forward();
  }

  @override
  void dispose() {
    _abertura?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final abertura = _abertura;
    if (abertura == null || abertura.isCompleted) return _estrutura(context, null);
    return AnimatedBuilder(
      animation: abertura,
      builder: (context, _) => _estrutura(context, _depoisDaEspera.transform(abertura.value)),
    );
  }

  /// [abertura] vai de 0 a 1 durante a animação de abertura; nulo fora dela.
  Widget _estrutura(BuildContext context, double? abertura) {
    final midia = MediaQuery.of(context);
    final topoSeguro = midia.padding.top;
    final recolhido = midia.viewInsets.bottom > 0;
    final temTitulo = widget.titulo != null || widget.marca == MarcaNoTopo.titulo;
    final altura = recolhido || !temTitulo
        ? _alturaRecolhida
        : widget.alturaTopo ?? (widget.marca == MarcaNoTopo.titulo ? _alturaComMarca : _alturaTopo);
    final alturaTotal = topoSeguro + altura;

    Widget cartao = Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(22), child: widget.corpo)),
          if (widget.rodape != null) Padding(padding: const EdgeInsets.fromLTRB(22, 0, 22, 22), child: widget.rodape),
        ],
      ),
    );
    if (abertura != null) {
      final subida = Curves.easeOutCubic.transform(const Interval(0.2, 0.85).transform(abertura));
      cartao = Transform.translate(offset: Offset(0, (1 - subida) * midia.size.height), child: cartao);
    }

    return Scaffold(
      body: Stack(
        children: [
          AnimatedPositioned(
            duration: _recolher,
            curve: Curves.easeOutCubic,
            top: 0,
            left: 0,
            right: 0,
            height: alturaTotal,
            child: _topo(context, topoSeguro, recolhido),
          ),
          AnimatedPositioned(
            duration: _recolher,
            curve: Curves.easeOutCubic,
            top: alturaTotal - _sobreposicao,
            left: 16,
            right: 16,
            bottom: 16 + midia.padding.bottom,
            child: cartao,
          ),
          if (abertura != null) ..._camadasDaAbertura(abertura, midia.size, topoSeguro, alturaTotal),
        ],
      ),
    );
  }

  Widget _topo(BuildContext context, double topoSeguro, bool recolhido) {
    final textos = Theme.of(context).textTheme;
    final titulo = widget.titulo;
    final marcaNaLinha = widget.marca == MarcaNoTopo.linha || (widget.marca == MarcaNoTopo.titulo && recolhido);

    final Widget? inicio;
    if (recolhido && titulo != null) {
      inicio = Text(
        titulo,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: textos.titleLarge?.copyWith(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
      );
    } else if (marcaNaLinha) {
      inicio = _MarcaNaLinha(destacada: recolhido || titulo == null);
    } else if (widget.sobretitulo != null) {
      inicio = Text(
        widget.sobretitulo!,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: textos.bodyMedium?.copyWith(color: corTextoNoTopo),
      );
    } else {
      inicio = null;
    }

    final estiloDoTitulo = textos.headlineSmall?.copyWith(
      color: Colors.white,
      fontSize: 26,
      height: 32 / 26,
      letterSpacing: -0.5,
    );

    return DecoratedBox(
      decoration: const BoxDecoration(gradient: degradeTopo),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          const Positioned.fill(child: Orbitas()),
          Positioned(
            top: topoSeguro + _topoDaLinha,
            left: 14,
            right: 14,
            height: _alturaDaLinha,
            child: Row(
              children: [
                if (widget.voltar)
                  BotaoNoTopo(
                    icone: Icons.arrow_back_rounded,
                    dica: 'Voltar',
                    aoTocar: () => Navigator.of(context).maybePop(),
                  ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(left: widget.voltar ? 8 : 10, right: 8),
                    child: Align(alignment: Alignment.centerLeft, child: inicio),
                  ),
                ),
                const BotaoTema(),
                for (final acao in widget.acoes) ...[const SizedBox(width: 8), acao],
              ],
            ),
          ),
          Positioned(
            top: topoSeguro + (widget.marca == MarcaNoTopo.titulo ? _topoDaMarca : _topoDoTitulo),
            left: 24,
            right: 24,
            child: IgnorePointer(
              ignoring: recolhido,
              child: AnimatedOpacity(
                opacity: recolhido ? 0 : 1,
                duration: _recolher,
                child: widget.marca == MarcaNoTopo.titulo
                    ? Row(
                        children: [
                          const Logo(tamanho: _tamanhoDaMarcaNoTitulo),
                          const SizedBox(width: 12),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text('ACS Diagnóstico', style: estiloDoTitulo),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (titulo != null)
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(titulo, style: estiloDoTitulo),
                            ),
                          ?widget.abaixoDoTitulo,
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// O azul da abertura recolhe até a altura do topo e some, enquanto o ícone voa do centro até a marca da tela.
  List<Widget> _camadasDaAbertura(double t, Size tela, double topoSeguro, double alturaTotal) {
    final movimento = Curves.easeInOutCubic.transform(const Interval(0.05, 0.7).transform(t));
    final recolhimento = Curves.easeOutCubic.transform(const Interval(0.05, 0.7).transform(t));
    final sumico = const Interval(0.72, 1).transform(t);
    final troca = const Interval(0.25, 0.6).transform(t);

    final inicio = Rect.fromCenter(
      center: tela.center(Offset.zero),
      width: tamanhoDoIconeDeAbertura,
      height: tamanhoDoIconeDeAbertura,
    );
    final alvo = switch (widget.marca) {
      MarcaNoTopo.titulo => Rect.fromLTWH(
        24,
        topoSeguro + _topoDaMarca,
        _tamanhoDaMarcaNoTitulo,
        _tamanhoDaMarcaNoTitulo,
      ),
      MarcaNoTopo.linha => Rect.fromLTWH(
        24,
        topoSeguro + _topoDaLinha + (_alturaDaLinha - _tamanhoDaMarcaNaLinha) / 2,
        _tamanhoDaMarcaNaLinha,
        _tamanhoDaMarcaNaLinha,
      ),
      MarcaNoTopo.nenhuma => Rect.fromCenter(center: Offset(tela.width / 2, alturaTotal / 2), width: 40, height: 40),
    };
    final icone = Rect.lerp(inicio, alvo, movimento)!;
    final raio = lerpDouble(tamanhoDoIconeDeAbertura / 2, alvo.width * 0.3, movimento)!;
    final opacidadeDoIcone = widget.marca == MarcaNoTopo.nenhuma ? 1 - const Interval(0.4, 0.75).transform(t) : 1.0;

    return [
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        height: lerpDouble(tela.height, alturaTotal, recolhimento),
        child: IgnorePointer(
          child: Opacity(opacity: 1 - sumico, child: const ColoredBox(color: corTopo)),
        ),
      ),
      Positioned.fromRect(
        rect: icone,
        child: IgnorePointer(
          child: ExcludeSemantics(
            child: Opacity(
              opacity: opacidadeDoIcone,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(raio),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Opacity(
                      opacity: 1 - troca,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(gradient: degradeDoIcone),
                        child: CustomPaint(painter: WifiDoIcone()),
                      ),
                    ),
                    Opacity(
                      opacity: troca,
                      child: ColoredBox(
                        color: Colors.white,
                        child: Icon(Icons.wifi_rounded, size: icone.width * 0.55, color: corAzul),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ];
  }
}

/// Quadrado com o Wi-Fi e o nome do app na linha dos botões; destacada quando é o único título do topo.
class _MarcaNaLinha extends StatelessWidget {
  const _MarcaNaLinha({required this.destacada});

  final bool destacada;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Logo(tamanho: _tamanhoDaMarcaNaLinha),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            'ACS Diagnóstico',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: destacada
                ? textos.titleLarge?.copyWith(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)
                : textos.bodyMedium?.copyWith(color: corTextoNoTopo, fontWeight: FontWeight.w600),
          ),
        ),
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

/// Círculo de destaque com anéis em volta, usado na tela de diagnóstico concluído.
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
