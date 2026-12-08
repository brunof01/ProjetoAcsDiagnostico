// Marca do app: o símbolo de Wi-Fi em azul num quadrado branco de cantos arredondados, para ler sobre o topo em degradê.

import 'package:flutter/material.dart';

import '../tema.dart';

class Logo extends StatelessWidget {
  const Logo({super.key, this.tamanho = 56});

  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamanho,
      height: tamanho,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(tamanho * 0.3)),
      child: Icon(Icons.wifi_rounded, size: tamanho * 0.55, color: corAzul),
    );
  }
}
