// Escolhe a tela do app: login sem sessão; com sessão, a situação do cliente leva ao primeiro acesso, a um aviso ou ao início.

import 'package:flutter/material.dart';

import '../componentes/estrutura_orbita.dart';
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
            tipo: _TipoAviso.erro,
          );
        }
        if (status.senhaExpirada) {
          return const _TelaAviso(
            mensagem: 'Sua senha temporária expirou. Fale com o seu provedor para receber uma nova.',
            rotulo: 'Voltar',
            aoTocar: sair,
            tipo: _TipoAviso.alerta,
          );
        }
        if (status.deveTrocarSenha) return TelaPrimeiroAcesso(status: status, aoConcluir: _recarregar);
        return TelaInicio(nome: status.nome);
      },
    );
  }
}

class _TelaAviso extends StatelessWidget {
  const _TelaAviso({
    required this.mensagem,
    required this.rotulo,
    required this.aoTocar,
    this.tipo = _TipoAviso.neutro,
  });

  final String mensagem;
  final String rotulo;
  final VoidCallback aoTocar;
  final _TipoAviso tipo;

  @override
  Widget build(BuildContext context) {
    final destaque = switch (tipo) {
      _TipoAviso.erro => const Color(0xFFFF9A9A),
      _TipoAviso.alerta => corLaranjaClaro,
      _TipoAviso.neutro => const Color(0xFFB8C7DA),
    };
    final voltar = rotulo == 'Voltar';
    return EstruturaOrbita(
      alturaTopo: 320,
      destaque: SimboloOrbita(icone: Icons.priority_high_rounded, corFundo: destaque),
      rodape: SizedBox(
        width: double.infinity,
        child: voltar
            ? OutlinedButton(onPressed: aoTocar, child: Text(rotulo))
            : FilledButton(onPressed: aoTocar, child: Text(rotulo)),
      ),
      corpo: Text(mensagem, style: Theme.of(context).textTheme.titleLarge?.copyWith(height: 1.35)),
    );
  }
}

enum _TipoAviso { erro, alerta, neutro }
