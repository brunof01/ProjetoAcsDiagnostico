// Login do cliente com CPF e senha, com acesso à tela "Esqueci a senha".

import 'package:flutter/material.dart';

import '../componentes/aviso.dart';
import '../componentes/botao_carregando.dart';
import '../componentes/logo.dart';
import '../core/conta.dart';
import '../core/cpf.dart';
import 'esqueci_senha.dart';

class TelaLogin extends StatefulWidget {
  const TelaLogin({super.key});

  @override
  State<TelaLogin> createState() => _TelaLoginState();
}

class _TelaLoginState extends State<TelaLogin> {
  final _cpf = TextEditingController();
  final _senha = TextEditingController();
  bool _mostrarSenha = false;
  bool _enviando = false;
  String? _erro;

  bool get _podeEntrar => apenasDigitos(_cpf.text).length == 11 && _senha.text.isNotEmpty && !_enviando;

  @override
  void dispose() {
    _cpf.dispose();
    _senha.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    setState(() {
      _erro = null;
      _enviando = true;
    });
    try {
      await entrar(_cpf.text, _senha.text);
    } on FalhaConta catch (falha) {
      if (mounted) setState(() => _erro = falha.mensagem);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: Logo()),
                  const SizedBox(height: 24),
                  Text('ACS Diagnóstico', style: tema.textTheme.headlineMedium, textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  Text(
                    'Entre com o CPF e a senha que o seu provedor enviou.',
                    textAlign: TextAlign.center,
                    style: tema.textTheme.bodyLarge?.copyWith(color: tema.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 32),
                  TextField(
                    controller: _cpf,
                    decoration: const InputDecoration(labelText: 'CPF', hintText: '000.000.000-00'),
                    keyboardType: TextInputType.number,
                    inputFormatters: [CpfInputFormatter()],
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _senha,
                    obscureText: !_mostrarSenha,
                    decoration: InputDecoration(
                      labelText: 'Senha',
                      suffixIcon: IconButton(
                        tooltip: _mostrarSenha ? 'Ocultar senha' : 'Mostrar senha',
                        icon: Icon(_mostrarSenha ? Icons.visibility_off : Icons.visibility),
                        onPressed: () => setState(() => _mostrarSenha = !_mostrarSenha),
                      ),
                    ),
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) {
                      if (_podeEntrar) _entrar();
                    },
                  ),
                  if (_erro != null) ...[
                    const SizedBox(height: 16),
                    Aviso(_erro!),
                  ],
                  const SizedBox(height: 24),
                  BotaoCarregando(rotulo: 'Entrar', aoTocar: _podeEntrar ? _entrar : null, carregando: _enviando),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const TelaEsqueciSenha()),
                    ),
                    child: const Text('Esqueci a senha'),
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
