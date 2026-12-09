// Escolhe a tela do app: login sem sessão; com sessão, a situação do cliente leva ao primeiro acesso, a um aviso ou ao início.

import 'package:flutter/material.dart';

import '../componentes/abertura.dart';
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
          if (aberturaPendente) return const TelaAbertura();
          return const EstruturaOrbita(
            marca: MarcaNoTopo.linha,
            corpo: Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator())),
          );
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
    final cores = CoresAcs.de(context);
    final (cor, fundo, icone) = switch (tipo) {
      _TipoAviso.erro => (cores.erro.cor, cores.erro.fundo, Icons.block_rounded),
      _TipoAviso.alerta => (cores.alerta.cor, cores.alerta.fundo, Icons.schedule_rounded),
      _TipoAviso.neutro => (corAzul, corAzul.withValues(alpha: 0.12), Icons.priority_high_rounded),
    };
    final voltar = rotulo == 'Voltar';
    return EstruturaOrbita(
      marca: MarcaNoTopo.linha,
      rodape: SizedBox(
        width: double.infinity,
        child: voltar
            ? OutlinedButton(onPressed: aoTocar, child: Text(rotulo))
            : FilledButton(onPressed: aoTocar, child: Text(rotulo)),
      ),
      corpo: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: fundo, borderRadius: BorderRadius.circular(18)),
              child: Icon(icone, color: cor, size: 28),
            ),
          ),
          const SizedBox(height: 18),
          Text(mensagem, style: Theme.of(context).textTheme.titleLarge?.copyWith(height: 1.35)),
        ],
      ),
    );
  }
}

enum _TipoAviso { erro, alerta, neutro }
