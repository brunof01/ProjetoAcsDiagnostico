import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/aparencia.dart';
import 'core/env.dart';
import 'core/supabase.dart';
import 'tema.dart';
import 'telas/entrada.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await carregarAparencia();
  final configurado = Env.supabaseUrlPreenchida && Env.supabasePublishableKeyPreenchida;
  if (configurado) {
    await conectarSupabase();
  }
  runApp(AcsApp(configurado: configurado));
}

class AcsApp extends StatelessWidget {
  const AcsApp({super.key, required this.configurado});

  final bool configurado;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: aparencia,
      builder: (context, modo, _) => MaterialApp(
        title: 'ACS Diagnóstico',
        theme: temaClaro,
        darkTheme: temaEscuro,
        themeMode: modo,
        builder: (context, tela) {
          final escuro = Theme.of(context).brightness == Brightness.dark;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: escuro ? Brightness.light : Brightness.dark,
              statusBarBrightness: escuro ? Brightness.dark : Brightness.light,
            ),
            child: tela!,
          );
        },
        home: configurado ? const Entrada() : const _SemConfiguracao(),
      ),
    );
  }
}

class _SemConfiguracao extends StatelessWidget {
  const _SemConfiguracao();

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: corTopo,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: degradeTopo),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                children: [
                  const Icon(Icons.settings_outlined, size: 48, color: corTurquesaClaro),
                  const SizedBox(height: 20),
                  Text('ACS Diagnóstico', style: textos.headlineSmall?.copyWith(color: Colors.white)),
                  const SizedBox(height: 12),
                  Text(
                    'App sem configuração. Preencha apps/mobile/env.json e rode com --dart-define-from-file=env.json.',
                    textAlign: TextAlign.center,
                    style: textos.bodyLarge?.copyWith(color: corTextoNoTopo, height: 1.5),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
