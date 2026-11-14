import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/env.dart';
import 'telas/entrada.dart';

Future<void> main() async {
  final configurado = Env.supabaseUrlPreenchida && Env.supabasePublishableKeyPreenchida;
  if (configurado) {
    await Supabase.initialize(url: Env.supabaseUrl, publishableKey: Env.supabasePublishableKey);
  }
  runApp(AcsApp(configurado: configurado));
}

class AcsApp extends StatelessWidget {
  const AcsApp({super.key, required this.configurado});

  final bool configurado;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ACS Diagnóstico',
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F6B5C))),
      home: configurado ? const Entrada() : const _SemConfiguracao(),
    );
  }
}

class _SemConfiguracao extends StatelessWidget {
  const _SemConfiguracao();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(
            child: Text(
              'App sem configuração. Preencha apps/mobile/env.json e rode com --dart-define-from-file=env.json.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
