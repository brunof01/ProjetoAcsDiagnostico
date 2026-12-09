// Velocímetro do teste rápido: arco de 0 a 1000 Mbps em escala não linear, com o ponteiro andando até a taxa medida.

import 'dart:math';

import 'package:flutter/material.dart';

import '../tema.dart';

const _marcas = [0, 5, 10, 50, 100, 250, 500, 1000];
const _inicio = 150 * pi / 180;
const _abertura = 240 * pi / 180;
const _largura = 300.0;
const _altura = 225.0;

/// Posição no arco, de 0 a 1: cada trecho entre duas marcas ocupa a mesma fatia, para as velocidades baixas não ficarem espremidas.
double fracaoDoVelocimetro(double mbps) {
  if (mbps <= 0) return 0;
  for (var i = 0; i < _marcas.length - 1; i++) {
    if (mbps < _marcas[i + 1]) {
      return (i + (mbps - _marcas[i]) / (_marcas[i + 1] - _marcas[i])) / (_marcas.length - 1);
    }
  }
  return 1;
}

class Velocimetro extends StatelessWidget {
  const Velocimetro({super.key, required this.mbps});

  final double mbps;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: _largura / _altura,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: fracaoDoVelocimetro(mbps)),
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
          builder: (context, fracao, _) => CustomPaint(
            painter: _Arco(
              fracao: fracao,
              trilho: Color.lerp(esquema.outlineVariant, esquema.surface, 0.35)!,
              texto: esquema.onSurfaceVariant,
              ponteiro: esquema.onSurface,
              centro: esquema.surface,
            ),
          ),
        ),
      ),
    );
  }
}

class _Arco extends CustomPainter {
  const _Arco({
    required this.fracao,
    required this.trilho,
    required this.texto,
    required this.ponteiro,
    required this.centro,
  });

  final double fracao;
  final Color trilho;
  final Color texto;
  final Color ponteiro;
  final Color centro;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / _largura);
    const meio = Offset(150, 150);
    final circulo = Rect.fromCircle(center: meio, radius: 120);
    final traco = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(circulo, _inicio, _abertura, false, traco..color = trilho);
    if (fracao > 0) {
      traco.shader = const LinearGradient(colors: [corAzul, corTurquesa]).createShader(circulo);
      canvas.drawArc(circulo, _inicio, _abertura * fracao, false, traco);
    }

    for (var i = 0; i < _marcas.length; i++) {
      final angulo = _inicio + _abertura * i / (_marcas.length - 1);
      final pintor = TextPainter(
        text: TextSpan(text: '${_marcas[i]}', style: TextStyle(fontSize: 12, color: texto)),
        textDirection: TextDirection.ltr,
      )..layout();
      final lugar = meio + Offset(cos(angulo), sin(angulo)) * 90;
      pintor.paint(canvas, lugar - Offset(pintor.width / 2, pintor.height / 2));
    }

    canvas
      ..save()
      ..translate(meio.dx, meio.dy)
      ..rotate(_inicio + _abertura * fracao)
      ..drawPath(
        Path()
          ..moveTo(0, -5.5)
          ..lineTo(94, 0)
          ..lineTo(0, 5.5)
          ..close(),
        Paint()..color = ponteiro,
      )
      ..restore()
      ..drawCircle(meio, 9, Paint()..color = ponteiro)
      ..drawCircle(meio, 3.5, Paint()..color = centro);
  }

  @override
  bool shouldRepaint(_Arco anterior) =>
      anterior.fracao != fracao ||
      anterior.trilho != trilho ||
      anterior.texto != texto ||
      anterior.ponteiro != ponteiro ||
      anterior.centro != centro;
}
