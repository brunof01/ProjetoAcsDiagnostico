// Teste rápido: mede a velocidade na hora, mostra o resultado e os últimos testes, que ficam só no aparelho.

import 'package:flutter/material.dart';

import '../componentes/aviso.dart';
import '../componentes/aviso_dados_moveis.dart';
import '../componentes/botao_carregando.dart';
import '../componentes/estrutura_orbita.dart';
import '../contrato/resultado.dart';
import '../core/historico_rapido.dart';
import '../core/tela_acesa.dart';
import '../tema.dart';
import '../testes/conexao.dart';
import '../testes/velocidade.dart';

class TelaTesteRapido extends StatefulWidget {
  const TelaTesteRapido({
    super.key,
    this.medir = _medirVelocidade,
    this.emDadosMoveis = usandoDadosMoveis,
    this.lerHistorico = lerTestesRapidos,
    this.guardar = guardarTesteRapido,
  });

  final Future<ResultadoTeste> Function(UsoDadosMoveis uso) medir;
  final Future<bool> Function() emDadosMoveis;
  final Future<List<TesteRapido>> Function() lerHistorico;
  final Future<List<TesteRapido>> Function(TesteRapido teste) guardar;

  @override
  State<TelaTesteRapido> createState() => _TelaTesteRapidoState();
}

Future<ResultadoTeste> _medirVelocidade(UsoDadosMoveis uso) => testarVelocidade(uso: uso);

const _servidorLimitou =
    'O servidor do teste limitou as medições da sua rede por um tempo, depois de muitos testes seguidos. '
    'Tente de novo mais tarde.';

class _TelaTesteRapidoState extends State<TelaTesteRapido> {
  List<TesteRapido> _historico = const [];
  TesteRapido? _atual;
  bool _medindo = false;
  String? _erro;

  /// Aviso que não é falha da internet do cliente, como o limite de testes do servidor.
  String? _aviso;

  @override
  void initState() {
    super.initState();
    _carregarHistorico();
  }

  @override
  void dispose() {
    if (_medindo) manterTelaAcesa(false);
    super.dispose();
  }

  Future<void> _carregarHistorico() async {
    final historico = await widget.lerHistorico();
    if (mounted) setState(() => _historico = historico);
  }

  Future<void> _testar() async {
    var uso = UsoDadosMoveis.semRedeMovel;
    if (await widget.emDadosMoveis()) {
      if (!mounted) return;
      final fazer = await showDialog<bool>(context: context, builder: (_) => const AvisoDadosMoveis(recusar: 'Cancelar'));
      if (fazer != true) return;
      uso = UsoDadosMoveis.confirmado;
    }
    if (!mounted) return;
    setState(() {
      _medindo = true;
      _erro = null;
      _aviso = null;
    });
    manterTelaAcesa(true);
    ResultadoTeste? resultado;
    try {
      resultado = await widget.medir(uso);
    } catch (_) {
      resultado = null;
    }
    manterTelaAcesa(false);
    final limitado = resultado?.erro?.codigo == erroLimiteDoServidor;
    final teste = resultado == null ? null : _testeRapido(resultado, redeMovel: uso == UsoDadosMoveis.confirmado);
    if (teste == null) {
      if (mounted) {
        setState(() {
          _medindo = false;
          if (limitado) {
            _aviso = _servidorLimitou;
          } else {
            _erro = resultado?.status == StatusTeste.naoSuportado
                ? 'O teste de velocidade não funciona neste aparelho.'
                : 'Não foi possível medir a velocidade. Confira se a internet está funcionando e tente de novo.';
          }
        });
      }
      return;
    }
    final historico = await widget.guardar(teste);
    if (mounted) {
      setState(() {
        _medindo = false;
        _atual = teste;
        _historico = historico;
        _aviso = limitado ? _servidorLimitou : null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final atual = _atual;
    final anteriores = atual == null ? _historico : _historico.skip(1).toList();
    return PopScope(
      canPop: !_medindo,
      child: EstruturaOrbita(
        voltar: !_medindo,
        sobretitulo: 'Teste rápido',
        titulo: _medindo ? 'Medindo a velocidade' : 'Velocidade da internet',
        rodape: SizedBox(
          width: double.infinity,
          child: BotaoCarregando(
            rotulo: atual == null ? 'Iniciar teste' : 'Testar de novo',
            aoTocar: _testar,
            carregando: _medindo,
          ),
        ),
        corpo: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_erro != null) ...[Aviso(_erro!), const SizedBox(height: 16)],
            if (_aviso != null) ...[Aviso(_aviso!, tipo: TipoAviso.dica), const SizedBox(height: 16)],
            if (_medindo)
              Text(
                'Leva cerca de 20 segundos. Não feche o app até terminar.',
                style: tema.textTheme.bodyLarge?.copyWith(height: 1.5),
              )
            else if (atual != null)
              _Resultado(atual)
            else
              Text(
                'Mede o download, o upload e o tempo de resposta da sua internet. Leva cerca de 20 segundos, '
                'e o resultado fica só no seu celular.',
                style: tema.textTheme.bodyLarge?.copyWith(height: 1.5),
              ),
            if (anteriores.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(atual == null ? 'Últimos testes' : 'Testes anteriores', style: tema.textTheme.titleMedium),
              const SizedBox(height: 4),
              for (final teste in anteriores) _LinhaHistorico(teste),
            ],
          ],
        ),
      ),
    );
  }
}

TesteRapido? _testeRapido(ResultadoTeste resultado, {required bool redeMovel}) {
  final dados = resultado.dados;
  if (dados == null || (dados['download_mbps'] == null && dados['upload_mbps'] == null)) return null;
  double? numero(String campo) => switch (dados[campo]) {
    final num valor => valor.toDouble(),
    _ => null,
  };
  return (
    quando: resultado.concluidoEm,
    downloadMbps: numero('download_mbps'),
    uploadMbps: numero('upload_mbps'),
    latenciaMs: numero('latencia_ms'),
    jitterMs: numero('jitter_ms'),
    redeMovel: redeMovel,
  );
}

String _numero(double? valor) {
  if (valor == null) return '—';
  return (valor >= 100 ? valor.toStringAsFixed(0) : valor.toStringAsFixed(1)).replaceAll('.', ',');
}

String _dois(int valor) => valor.toString().padLeft(2, '0');

class _Resultado extends StatelessWidget {
  const _Resultado(this.teste);

  final TesteRapido teste;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _Medida(rotulo: 'Download', valor: _numero(teste.downloadMbps), unidade: 'Mbps')),
            const SizedBox(width: 10),
            Expanded(child: _Medida(rotulo: 'Upload', valor: _numero(teste.uploadMbps), unidade: 'Mbps')),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _Medida(rotulo: 'Latência', valor: _numero(teste.latenciaMs), unidade: 'ms')),
            const SizedBox(width: 10),
            Expanded(child: _Medida(rotulo: 'Variação', valor: _numero(teste.jitterMs), unidade: 'ms')),
          ],
        ),
      ],
    );
  }
}

class _Medida extends StatelessWidget {
  const _Medida({required this.rotulo, required this.valor, required this.unidade});

  final String rotulo;
  final String valor;
  final String unidade;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: CoresAcs.de(context).campo, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(rotulo, style: tema.textTheme.bodySmall?.copyWith(color: tema.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: valor, style: tema.textTheme.headlineSmall),
                TextSpan(text: ' $unidade', style: tema.textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LinhaHistorico extends StatelessWidget {
  const _LinhaHistorico(this.teste);

  final TesteRapido teste;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final quando = teste.quando;
    final apagado = tema.textTheme.bodySmall?.copyWith(color: tema.colorScheme.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_dois(quando.day)}/${_dois(quando.month)} às ${_dois(quando.hour)}:${_dois(quando.minute)}',
                  style: tema.textTheme.bodyMedium,
                ),
                if (teste.redeMovel) Text('Dados móveis', style: apagado),
              ],
            ),
          ),
          Semantics(
            label: 'download ${_numero(teste.downloadMbps)}, upload ${_numero(teste.uploadMbps)} Mbps',
            excludeSemantics: true,
            child: Text(
              '↓ ${_numero(teste.downloadMbps)}  ↑ ${_numero(teste.uploadMbps)} Mbps',
              style: tema.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
