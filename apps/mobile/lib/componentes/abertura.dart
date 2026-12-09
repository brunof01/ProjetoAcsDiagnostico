// Abertura do app: o mesmo quadro da abertura do Android (azul do topo com o ícone no centro), que a primeira tela anima até virar o topo.

import 'package:flutter/material.dart';

import '../tema.dart';

/// Verdadeiro do início do app até a primeira tela com topo fazer a animação de abertura.
bool aberturaPendente = false;

/// Diâmetro do círculo do ícone, o mesmo de drawable/icone_abertura.xml, que o Android mostra antes do app abrir.
const tamanhoDoIconeDeAbertura = 160.0;

/// Espera com o quadro da abertura, enquanto a conta carrega logo depois de abrir o app.
class TelaAbertura extends StatelessWidget {
  const TelaAbertura({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: corTopo,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const Center(child: IconeDeAbertura()),
          Center(
            child: Transform.translate(
              offset: const Offset(0, tamanhoDoIconeDeAbertura / 2 + 44),
              child: const SizedBox.square(
                dimension: 28,
                child: CircularProgressIndicator(strokeWidth: 3, color: corTurquesaClaro, semanticsLabel: 'Carregando'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ícone do app como a abertura do Android mostra: círculo em degradê azul e turquesa com o Wi-Fi branco.
class IconeDeAbertura extends StatelessWidget {
  const IconeDeAbertura({super.key});

  @override
  Widget build(BuildContext context) {
    return const ExcludeSemantics(
      child: SizedBox.square(
        dimension: tamanhoDoIconeDeAbertura,
        child: DecoratedBox(
          decoration: BoxDecoration(shape: BoxShape.circle, gradient: degradeDoIcone),
          child: CustomPaint(painter: WifiDoIcone()),
        ),
      ),
    );
  }
}

/// Degradê do fundo do ícone do app, do azul ao turquesa.
const degradeDoIcone = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [corAzul, corTurquesa],
);

/// Wi-Fi branco do ícone do app, no mesmo traço e proporção do ícone do Android.
class WifiDoIcone extends CustomPainter {
  const WifiDoIcone();

  @override
  void paint(Canvas canvas, Size size) {
    final escala = size.shortestSide * 0.55 / 24;
    canvas
      ..translate(size.width / 2 - 12 * escala, size.height / 2 - 12 * escala)
      ..scale(escala);
    final caminho = Path()
      ..moveTo(2, 8.8)
      ..arcToPoint(const Offset(22, 8.8), radius: const Radius.circular(15))
      ..moveTo(5, 12.5)
      ..arcToPoint(const Offset(19, 12.5), radius: const Radius.circular(10))
      ..moveTo(8.5, 16)
      ..arcToPoint(const Offset(15.5, 16), radius: const Radius.circular(5))
      ..moveTo(12, 19.5)
      ..lineTo(12.01, 19.5);
    canvas.drawPath(
      caminho,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(WifiDoIcone oldDelegate) => false;
}
