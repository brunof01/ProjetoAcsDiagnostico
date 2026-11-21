// Escolhe a tela do app: login sem sessão; com sessão, a situação do cliente leva ao primeiro acesso, a um aviso ou ao início.

import 'package:flutter/material.dart';

import '../core/conta.dart';
import '../tema.dart';
import 'inicio.dart';
import 'login.dart';
import 'primeiro_acesso.dart';

class Entrada extends StatelessWidget {
  const Entrada({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: mudancasDeSessao,
      builder: (context, _) => logado ? const _ContaLogada() : const TelaLogin(),
    );
  }
}

class _ContaLogada extends StatefulWidget {
  const _ContaLogada();

  @override
  State<_ContaLogada> createState() => _ContaLogadaState();
}

class _ContaLogadaState extends State<_ContaLogada> {
  late Future<StatusCliente?> _status = buscarStatus();

  void _recarregar() => setState(() {
        _status = buscarStatus();
      });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _status,
      builder: (context, resultado) {
        if (resultado.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (resultado.hasError) {
          final erro = resultado.error;
          return _TelaAviso(
            mensagem: erro is FalhaConta ? erro.mensagem : 'Não foi possível carregar a sua conta.',
            rotulo: 'Tentar de novo',
            aoTocar: _recarregar,
          );
        }

        final status = resultado.data;
        if (status == null) {
          return const _TelaAviso(mensagem: 'Esta conta não pode usar o app.', rotulo: 'Voltar', aoTocar: sair);
        }
        if (status.bloqueado) {
          return const _TelaAviso(
            mensagem: 'Seu acesso está bloqueado. Fale com o seu provedor.',
            rotulo: 'Voltar',
            aoTocar: sair,
          );
        }
        if (status.senhaExpirada) {
          return const _TelaAviso(
            mensagem: 'Sua senha temporária expirou. Fale com o seu provedor para receber uma nova.',
            rotulo: 'Voltar',
            aoTocar: sair,
          );
        }
        if (status.deveTrocarSenha) return TelaPrimeiroAcesso(status: status, aoConcluir: _recarregar);
        return TelaInicio(nome: status.nome);
      },
    );
  }
}

class _TelaAviso extends StatelessWidget {
  const _TelaAviso({required this.mensagem, required this.rotulo, required this.aoTocar});

  final String mensagem;
  final String rotulo;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(Icons.error_outline_rounded, size: 48, color: CoresAcs.de(context).erro.cor),
                const SizedBox(height: 24),
                Text(mensagem, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 32),
                FilledButton(onPressed: aoTocar, child: Text(rotulo)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
