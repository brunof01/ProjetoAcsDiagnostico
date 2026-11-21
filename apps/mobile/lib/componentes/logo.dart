// Marca do app: o símbolo de Wi-Fi num quadrado azul de cantos arredondados.

import 'package:flutter/material.dart';

class Logo extends StatelessWidget {
  const Logo({super.key, this.tamanho = 56});

  final double tamanho;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Container(
      width: tamanho,
      height: tamanho,
      decoration: BoxDecoration(color: esquema.primary, borderRadius: BorderRadius.circular(tamanho * 0.25)),
      child: Icon(Icons.wifi_rounded, size: tamanho * 0.55, color: esquema.onPrimary),
    );
  }
}
