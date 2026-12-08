// Primeiro acesso ou senha resetada: aceite do termo de uso (se pendente) e troca da senha temporária.

import 'package:flutter/material.dart';

import '../componentes/aviso.dart';
import '../componentes/botao_carregando.dart';
import '../componentes/estrutura_orbita.dart';
import '../componentes/texto_termo.dart';
import '../core/conta.dart';
import '../tema.dart';

class TelaPrimeiroAcesso extends StatefulWidget {
  const TelaPrimeiroAcesso({super.key, required this.status, required this.aoConcluir});

  final StatusCliente status;
  final VoidCallback aoConcluir;

  @override
  State<TelaPrimeiroAcesso> createState() => _TelaPrimeiroAcessoState();
}

class _TelaPrimeiroAcessoState extends State<TelaPrimeiroAcesso> {
  final _senha = TextEditingController();
  final _confirmacao = TextEditingController();
  bool _aceitouTermo = false;
  bool _mostrarSenha = false;
  bool _enviando = false;
  String? _erro;

  bool get _termoPendente => widget.status.termoPendente;

  bool get _podeSalvar =>
      (!_termoPendente || _aceitouTermo) && _senha.text.isNotEmpty && _confirmacao.text.isNotEmpty && !_enviando;

  @override
  void dispose() {
    _senha.dispose();
    _confirmacao.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (_senha.text != _confirmacao.text) {
      setState(() => _erro = 'As senhas não conferem.');
      return;
    }
    setState(() {
      _erro = null;
      _enviando = true;
    });
    try {
      await trocarSenha(novaSenha: _senha.text, aceitouTermo: _aceitouTermo);
      widget.aoConcluir();
    } on FalhaConta catch (falha) {
      if (mounted) setState(() => _erro = falha.mensagem);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final olhoSenha = IconButton(
      tooltip: _mostrarSenha ? 'Ocultar senha' : 'Mostrar senha',
      icon: Icon(_mostrarSenha ? Icons.visibility_off : Icons.visibility),
      onPressed: () => setState(() => _mostrarSenha = !_mostrarSenha),
    );

    final secundario = tema.textTheme.bodyMedium?.copyWith(color: tema.colorScheme.onSurfaceVariant, height: 1.5);

    return EstruturaOrbita(
      alturaTopo: 190,
      sobretitulo: 'ACS Diagnóstico',
      titulo: _termoPendente ? 'Primeiro acesso' : 'Nova senha',
      acoes: [
        TextButton(
          onPressed: sair,
          style: TextButton.styleFrom(foregroundColor: corTurquesaClaro, backgroundColor: const Color(0x1FFFFFFF)),
          child: const Text('Sair'),
        ),
      ],
      rodape: BotaoCarregando(
        rotulo: 'Salvar e continuar',
        aoTocar: _podeSalvar ? _salvar : null,
        carregando: _enviando,
      ),
      corpo: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _termoPendente
                ? 'Olá, ${widget.status.nome.split(' ').first}! Antes de começar, leia o termo de uso.'
                : 'Olá, ${widget.status.nome.split(' ').first}! Crie uma senha nova para continuar.',
            style: tema.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600, height: 1.5),
          ),
          if (_termoPendente) ...[
            const SizedBox(height: 14),
            const TextoTermo(),
            const SizedBox(height: 4),
            CheckboxListTile(
              value: _aceitouTermo,
              onChanged: (valor) => setState(() => _aceitouTermo = valor ?? false),
              title: const Text('Li e aceito o termo de uso'),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
            ),
          ],
          const SizedBox(height: 18),
          Text('Crie a sua senha', style: tema.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text('Use pelo menos 8 caracteres. Ela não pode ser o seu CPF nem a senha temporária.', style: secundario),
          const SizedBox(height: 14),
          TextField(
            controller: _senha,
            obscureText: !_mostrarSenha,
            decoration: InputDecoration(labelText: 'Nova senha', suffixIcon: olhoSenha),
            textInputAction: TextInputAction.next,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _confirmacao,
            obscureText: !_mostrarSenha,
            decoration: const InputDecoration(labelText: 'Confirme a nova senha'),
            textInputAction: TextInputAction.done,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) {
              if (_podeSalvar) _salvar();
            },
          ),
          if (_erro != null) ...[
            const SizedBox(height: 14),
            Aviso(_erro!),
          ],
        ],
      ),
    );
  }
}
