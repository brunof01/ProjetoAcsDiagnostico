// Tema escolhido pelo cliente (claro ou escuro), guardado no aparelho; sem escolha, segue o tema do celular.

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _chave = 'aparencia';

final aparencia = ValueNotifier<ThemeMode>(ThemeMode.system);

Future<void> carregarAparencia() async {
  try {
    final salvo = await SharedPreferencesAsync().getString(_chave);
    aparencia.value = ThemeMode.values.firstWhere((modo) => modo.name == salvo, orElse: () => ThemeMode.system);
  } on Exception {
    aparencia.value = ThemeMode.system;
  }
}

Future<void> escolherAparencia(ThemeMode modo) async {
  aparencia.value = modo;
  await SharedPreferencesAsync().setString(_chave, modo.name);
}
