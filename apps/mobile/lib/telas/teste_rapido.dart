// Teste rápido: mede a velocidade na hora com o velocímetro ao vivo, mostra o resultado e os últimos testes, que ficam só no aparelho.

import 'package:flutter/material.dart';

import '../componentes/aviso.dart';
import '../componentes/aviso_dados_moveis.dart';
import '../componentes/estrutura_orbita.dart';
import '../componentes/velocimetro.dart';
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

  final Future<ResultadoTeste> Function(UsoDadosMoveis uso, void Function(ProgressoVelocidade progresso) aoProgredir)
  medir;
  final Future<bool> Function() emDadosMoveis;
  final Future<List<TesteRapido>> Function() lerHistorico;
  final Future<List<TesteRapido>> Function(TesteRapido teste) guardar;

  @override
  State<TelaTesteRapido> createState() => _TelaTesteRapidoState();
}

Future<ResultadoTeste> _medirVelocidade(UsoDadosMoveis uso, void Function(ProgressoVelocidade progresso) aoProgredir) =>
    testarVelocidade(uso: uso, aoProgredir: aoProgredir);

const _servidorLimitou =
    'O servidor do teste limitou as medições da sua rede por um tempo, depois de muitos testes seguidos. '
    'Tente de novo mais tarde.';

class _TelaTesteRapidoState extends State<TelaTesteRapido> {
  List<TesteRapido> _historico = const [];
  TesteRapido? _atual;
  bool _medindo = false;
  String? _erro;
  FaseVelocidade? _fase;
  double _aoVivo = 0;
  double? _downloadAoVivo;
  final _pings = <double>[];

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
      _fase = null;
      _aoVivo = 0;
      _downloadAoVivo = null;
      _pings.clear();
    });
    manterTelaAcesa(true);
    ResultadoTeste? resultado;
    try {
      resultado = await widget.medir(uso, _aoProgredir);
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

  void _aoProgredir(ProgressoVelocidade progresso) {
    if (!mounted || !_medindo) return;
    setState(() {
      _fase = progresso.fase;
      _aoVivo = progresso.valor;
      switch (progresso.fase) {
        case FaseVelocidade.latencia:
          _pings.add(progresso.valor);
        case FaseVelocidade.download:
          _downloadAoVivo = progresso.valor;
        case FaseVelocidade.upload:
          break;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final atual = _atual;
    final anteriores = atual == null ? _historico : _historico.skip(1).toList();

    final ({String valor, String unidade, String? rotulo, double ponteiro}) mostrador;
    final List<_Chip>? chips;
    if (_medindo) {
      final fase = _fase;
      final latencia = fase == FaseVelocidade.latencia || _pings.isEmpty ? null : estatisticasDeLatencia(_pings);
      mostrador = switch (fase) {
        null => (valor: '—', unidade: 'Mbps', rotulo: 'Conectando', ponteiro: 0),
        FaseVelocidade.latencia => (valor: _numero(_aoVivo), unidade: 'ms', rotulo: 'Ping', ponteiro: 0),
        FaseVelocidade.download => (valor: _numero(_aoVivo), unidade: 'Mbps', rotulo: 'Download', ponteiro: _aoVivo),
        FaseVelocidade.upload => (valor: _numero(_aoVivo), unidade: 'Mbps', rotulo: 'Upload', ponteiro: _aoVivo),
      };
      chips = [
        _Chip('Ping', _numero(latencia?.latencia), 'ms', ativo: fase == FaseVelocidade.latencia),
        _Chip('Variação', _numero(latencia?.jitter), 'ms'),
        _Chip(
          'Download',
          _numero(fase == FaseVelocidade.upload ? _downloadAoVivo : null),
          'Mbps',
          ativo: fase == FaseVelocidade.download,
        ),
        _Chip('Upload', '—', 'Mbps', ativo: fase == FaseVelocidade.upload),
      ];
    } else if (atual != null) {
      final principal = atual.downloadMbps != null;
      final mbps = principal ? atual.downloadMbps : atual.uploadMbps;
      mostrador = (
        valor: _numero(mbps),
        unidade: 'Mbps',
        rotulo: principal ? 'Download' : 'Upload',
        ponteiro: mbps ?? 0,
      );
      chips = [
        _Chip('Ping', _numero(atual.latenciaMs), 'ms'),
        _Chip('Variação', _numero(atual.jitterMs), 'ms'),
        _Chip('Download', _numero(atual.downloadMbps), 'Mbps'),
        _Chip('Upload', _numero(atual.uploadMbps), 'Mbps'),
      ];
    } else {
      mostrador = (valor: '—', unidade: 'Mbps', rotulo: null, ponteiro: 0);
      chips = null;
    }

    return PopScope(
      canPop: !_medindo,
      child: EstruturaOrbita(
        voltar: !_medindo,
        titulo: _medindo ? 'Medindo a velocidade' : 'Velocidade da internet',
        rodape: _medindo
            ? SizedBox(
                height: 54,
                child: Center(
                  child: Text(
                    'Não feche o app até terminar.',
                    style: tema.textTheme.bodyMedium?.copyWith(color: tema.colorScheme.onSurfaceVariant),
                  ),
                ),
              )
            : FilledButton(onPressed: _testar, child: Text(atual == null ? 'Iniciar teste' : 'Testar de novo')),
        corpo: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_erro != null) ...[Aviso(_erro!), const SizedBox(height: 16)],
            if (_aviso != null) ...[Aviso(_aviso!, tipo: TipoAviso.dica), const SizedBox(height: 16)],
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: Velocimetro(mbps: mostrador.ponteiro),
              ),
            ),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: mostrador.valor,
                    style: tema.textTheme.headlineMedium?.copyWith(
                      fontSize: 48,
                      height: 52 / 48,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                    ),
                  ),
                  TextSpan(
                    text: ' ${mostrador.unidade}',
                    style: tema.textTheme.bodyLarge?.copyWith(color: tema.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
            ),
            if (mostrador.rotulo != null)
              Text(
                mostrador.rotulo!,
                textAlign: TextAlign.center,
                style: tema.textTheme.bodyMedium?.copyWith(
                  color: CoresAcs.de(context).acentoTexto,
                  fontWeight: FontWeight.w600,
                ),
              ),
            if (chips != null) ...[
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (indice, chip) in chips.indexed) ...[
                    if (indice > 0) const SizedBox(width: 8),
                    Expanded(child: chip),
                  ],
                ],
              ),
            ] else ...[
              const SizedBox(height: 12),
              Text(
                'Mede o download, o upload e o tempo de resposta da sua internet. Leva cerca de 20 segundos, '
                'e o resultado fica só no seu celular.',
                textAlign: TextAlign.center,
                style: tema.textTheme.bodyMedium?.copyWith(color: tema.colorScheme.onSurfaceVariant, height: 1.5),
              ),
            ],
            if (anteriores.isNotEmpty) ...[
              const SizedBox(height: 22),
              Text(atual == null ? 'Últimos testes' : 'Testes anteriores', style: tema.textTheme.titleMedium),
              const SizedBox(height: 2),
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

/// Uma das quatro medidas embaixo do velocímetro; com contorno azul enquanto a fase dela está sendo medida.
class _Chip extends StatelessWidget {
  const _Chip(this.rotulo, this.valor, this.unidade, {this.ativo = false});

  final String rotulo;
  final String valor;
  final String unidade;
  final bool ativo;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final pequeno = tema.textTheme.labelSmall?.copyWith(
      color: tema.colorScheme.onSurfaceVariant,
      fontSize: 11,
      letterSpacing: 0,
    );
    return Semantics(
      label: '$rotulo: $valor $unidade',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: CoresAcs.de(context).campo,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ativo ? corAzul : Colors.transparent, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(rotulo, style: pequeno, maxLines: 1, overflow: TextOverflow.ellipsis),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(valor, style: tema.textTheme.titleLarge?.copyWith(fontSize: 20, fontWeight: FontWeight.w800)),
            ),
            Text(unidade, style: pequeno),
          ],
        ),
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
