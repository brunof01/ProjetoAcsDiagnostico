// Conta do cliente no Supabase: login, situação, troca de senha no primeiro acesso, dados do provedor e saída.

import 'package:supabase_flutter/supabase_flutter.dart';

import 'cpf.dart';
import 'historico_rapido.dart';

class StatusCliente {
  const StatusCliente({
    required this.nome,
    required this.bloqueado,
    required this.deveTrocarSenha,
    required this.senhaExpirada,
    required this.termoPendente,
  });

  factory StatusCliente.deJson(Map<String, dynamic> json) => StatusCliente(
        nome: json['nome'] as String,
        bloqueado: json['bloqueado'] as bool,
        deveTrocarSenha: json['deve_trocar_senha'] as bool,
        senhaExpirada: json['senha_expirada'] as bool,
        termoPendente: json['termo_pendente'] as bool,
      );

  final String nome;
  final bool bloqueado;
  final bool deveTrocarSenha;
  final bool senhaExpirada;
  final bool termoPendente;
}

class FalhaConta implements Exception {
  const FalhaConta(this.mensagem);

  final String mensagem;
}

const _credenciaisInvalidas = 'CPF ou senha incorretos. Se não conseguir entrar, fale com o seu provedor.';
const _muitasTentativas = 'Muitas tentativas. Aguarde alguns minutos e tente de novo.';
const _semConexao = 'Não foi possível conectar. Confira a internet e tente de novo.';
const _sessaoExpirada = 'Sua sessão expirou. Saia e entre de novo.';
const _erroGenerico = 'Não foi possível concluir. Tente de novo em instantes.';

const _mensagensTrocaSenha = {
  'senha_curta': 'A senha precisa ter pelo menos 8 caracteres.',
  'senha_longa': 'A senha pode ter no máximo 72 caracteres.',
  'senha_igual_cpf': 'A senha não pode ser o seu CPF.',
  'senha_igual_temporaria': 'A nova senha precisa ser diferente da senha temporária.',
  'termo_nao_aceito': 'Para continuar, aceite o termo de uso.',
  'senha_expirada': 'Sua senha temporária expirou. Fale com o seu provedor para receber uma nova.',
  'cliente_bloqueado': 'Seu acesso está bloqueado. Fale com o seu provedor.',
};

SupabaseClient get _supabase => Supabase.instance.client;

Stream<AuthState> get mudancasDeSessao => _supabase.auth.onAuthStateChange;

bool get logado => _supabase.auth.currentSession != null;

Future<void> entrar(String cpf, String senha) async {
  try {
    await _supabase.auth.signInWithPassword(email: emailInterno(cpf), password: senha);
  } on AuthException catch (erro) {
    final status = int.tryParse(erro.statusCode ?? '');
    if (status == 429) throw const FalhaConta(_muitasTentativas);
    if (status != null && status < 500) throw const FalhaConta(_credenciaisInvalidas);
    throw const FalhaConta(_semConexao);
  } on Exception {
    throw const FalhaConta(_semConexao);
  }
}

Future<StatusCliente?> buscarStatus() async {
  try {
    final linhas = await _supabase.rpc('meu_status') as List<dynamic>;
    return linhas.isEmpty ? null : StatusCliente.deJson(linhas.first as Map<String, dynamic>);
  } on Exception {
    throw const FalhaConta(_semConexao);
  }
}

Future<void> trocarSenha({required String novaSenha, required bool aceitouTermo}) async {
  final email = _supabase.auth.currentUser?.email;
  try {
    await _supabase.functions.invoke(
      'trocar-senha',
      body: {'nova_senha': novaSenha, 'aceitou_termo': aceitouTermo},
    );
  } on FunctionException catch (erro) {
    if (erro.status == 401) throw const FalhaConta(_sessaoExpirada);
    final detalhes = erro.details;
    final codigo = detalhes is Map ? detalhes['erro'] : null;
    throw FalhaConta(_mensagensTrocaSenha[codigo] ?? _erroGenerico);
  } on Exception {
    throw const FalhaConta(_semConexao);
  }

  if (email == null) return sair();
  try {
    await _supabase.auth.signInWithPassword(email: email, password: novaSenha);
  } on Exception {
    await sair();
  }
}

Future<({String nome, String? telefone})> buscarProvedor() async {
  try {
    final linha = await _supabase.from('configuracoes').select('nome_provedor, telefone_suporte').single();
    return (nome: linha['nome_provedor'] as String, telefone: linha['telefone_suporte'] as String?);
  } on Exception {
    throw const FalhaConta(_semConexao);
  }
}

Future<void> sair() async {
  await apagarTestesRapidos();
  await _supabase.auth.signOut();
}
