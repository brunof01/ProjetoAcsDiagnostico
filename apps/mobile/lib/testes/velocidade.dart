// Teste velocidade: latência, download e upload até a Cloudflare, medidos fora da linha de execução da tela; único lugar do app que conhece os endereços do teste.

import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import '../contrato/resultado.dart';
import '../core/plataforma.dart';

enum UsoDadosMoveis { semRedeMovel, confirmado, recusado }

typedef MedicaoVelocidade = ({
  double? downloadMbps,
  double? uploadMbps,
  double? latenciaMs,
  double? jitterMs,
  int? bytesBaixados,
  int? bytesEnviados,
  int? conexoes,

  /// Download ou upload ficou sem medida porque o servidor recusou por excesso de testes (HTTP 429).
  bool servidorLimitou,
});

enum FaseVelocidade { latencia, download, upload }

/// Medida parcial enviada durante o teste: o tempo de resposta (ms) na latência e a taxa do último segundo (Mbps) no download e no upload.
typedef ProgressoVelocidade = ({FaseVelocidade fase, double valor});

typedef _Fase = ({double? mbps, int bytes, bool limitado});

final _cloudflare = Uri.https('speed.cloudflare.com');
const erroLimiteDoServidor = 'limite_do_servidor';
const _conexoes = 4;
const _duracaoPorFase = Duration(seconds: 8);
const _blocoDownload = 25000000;
const _primeiroBlocoUpload = 256 * 1024;
const _maiorBlocoUpload = 8 * 1024 * 1024;
const _tamanhoDoPedaco = 64 * 1024;
const _medidasDeLatencia = 10;
const _limiteDaLatencia = Duration(seconds: 5);
const _limiteDeConexao = Duration(seconds: 5);
const _intervaloDoProgresso = Duration(milliseconds: 250);
final _pedacoDeZeros = Uint8List(_tamanhoDoPedaco);

Future<ResultadoTeste> testarVelocidade({
  UsoDadosMoveis uso = UsoDadosMoveis.semRedeMovel,
  Uri? servidor,
  Duration duracaoPorFase = _duracaoPorFase,
  void Function(ProgressoVelocidade progresso)? aoProgredir,
}) async {
  final iniciadoEm = DateTime.now();
  if (!Plataforma.ehAndroid && !Plataforma.ehIos) {
    return ResultadoTeste(
      tipo: TipoTeste.velocidade,
      status: StatusTeste.naoSuportado,
      iniciadoEm: iniciadoEm,
      concluidoEm: DateTime.now(),
    );
  }
  if (uso == UsoDadosMoveis.recusado) {
    return ResultadoTeste.falha(TipoTeste.velocidade, iniciadoEm, 'recusado_rede_movel');
  }
  final alvo = servidor ?? _cloudflare;
  final medicao = await _medirAvisando(alvo, duracaoPorFase, aoProgredir);
  return resultadoDaVelocidade(alvo.host, medicao, uso == UsoDadosMoveis.confirmado, iniciadoEm, DateTime.now());
}

Future<MedicaoVelocidade> _medirAvisando(
  Uri alvo,
  Duration duracaoPorFase,
  void Function(ProgressoVelocidade progresso)? aoProgredir,
) async {
  if (aoProgredir == null) return _medirEmOutraLinha(alvo, duracaoPorFase, null);
  final porta = ReceivePort();
  porta.listen((mensagem) => aoProgredir(mensagem as ProgressoVelocidade));
  try {
    return await _medirEmOutraLinha(alvo, duracaoPorFase, porta.sendPort);
  } finally {
    porta.close();
  }
}

/// Função à parte para o isolate levar só o alvo, a duração e a porta, e não o retorno de chamada da tela.
Future<MedicaoVelocidade> _medirEmOutraLinha(Uri alvo, Duration duracaoPorFase, SendPort? aviso) =>
    Isolate.run(() => _medir(alvo, duracaoPorFase, aviso));

Future<MedicaoVelocidade> _medir(Uri alvo, Duration duracaoPorFase, SendPort? aviso) async {
  void Function(double valor) avisar(FaseVelocidade fase) =>
      (valor) => aviso?.send((fase: fase, valor: valor));
  final latencia = await _medirLatencia(alvo, avisar(FaseVelocidade.latencia));
  final download = await _medirDownload(alvo, duracaoPorFase, avisar(FaseVelocidade.download));
  final upload = await _medirUpload(alvo, duracaoPorFase, avisar(FaseVelocidade.upload));
  return (
    downloadMbps: download.mbps,
    uploadMbps: upload.mbps,
    latenciaMs: latencia?.latencia,
    jitterMs: latencia?.jitter,
    bytesBaixados: download.bytes,
    bytesEnviados: upload.bytes,
    conexoes: _conexoes,
    servidorLimitou: (download.mbps == null && download.limitado) || (upload.mbps == null && upload.limitado),
  );
}

ResultadoTeste resultadoDaVelocidade(
  String servidor,
  MedicaoVelocidade medicao,
  bool? redeMovelConfirmada,
  DateTime iniciadoEm,
  DateTime concluidoEm,
) {
  final download = medicao.downloadMbps;
  final upload = medicao.uploadMbps;
  if (download == null && upload == null) {
    return ResultadoTeste(
      tipo: TipoTeste.velocidade,
      status: StatusTeste.erro,
      iniciadoEm: iniciadoEm,
      concluidoEm: concluidoEm,
      erro: ErroTeste(medicao.servidorLimitou ? erroLimiteDoServidor : 'sem_resposta'),
    );
  }
  final faltou = download == null
      ? 'download_falhou'
      : upload == null
      ? 'upload_falhou'
      : null;
  return ResultadoTeste(
    tipo: TipoTeste.velocidade,
    status: download != null && upload != null ? StatusTeste.ok : StatusTeste.parcial,
    iniciadoEm: iniciadoEm,
    concluidoEm: concluidoEm,
    dados: {
      'servidor': servidor,
      'download_mbps': ?download,
      'upload_mbps': ?upload,
      'latencia_ms': ?medicao.latenciaMs,
      'jitter_ms': ?medicao.jitterMs,
      'bytes_baixados': ?medicao.bytesBaixados,
      'bytes_enviados': ?medicao.bytesEnviados,
      'conexoes_paralelas': ?medicao.conexoes,
      'rede_movel_confirmada': ?redeMovelConfirmada,
    },
    erro: faltou == null ? null : ErroTeste(medicao.servidorLimitou ? erroLimiteDoServidor : faltou),
  );
}

({double latencia, double? jitter}) estatisticasDeLatencia(List<double> tempos) {
  final ordenados = [...tempos]..sort();
  final meio = ordenados.length ~/ 2;
  final mediana = ordenados.length.isOdd ? ordenados[meio] : (ordenados[meio - 1] + ordenados[meio]) / 2;
  if (tempos.length < 2) return (latencia: umaCasa(mediana), jitter: null);
  var variacao = 0.0;
  for (var i = 1; i < tempos.length; i++) {
    variacao += (tempos[i] - tempos[i - 1]).abs();
  }
  return (latencia: umaCasa(mediana), jitter: umaCasa(variacao / (tempos.length - 1)));
}

Future<({double latencia, double? jitter})?> _medirLatencia(Uri servidor, void Function(double ms) aoMedir) async {
  final total = Stopwatch()..start();
  try {
    final enderecos = await InternetAddress.lookup(servidor.host).timeout(_limiteDaLatencia);
    if (enderecos.isEmpty) return null;
    final tempos = <double>[];
    for (var i = 0; i < _medidasDeLatencia && total.elapsed < _limiteDaLatencia; i++) {
      final cronometro = Stopwatch()..start();
      try {
        final conexao = await Socket.connect(enderecos.first, servidor.port, timeout: _limiteDaLatencia - total.elapsed);
        tempos.add(cronometro.elapsedMicroseconds / 1000);
        aoMedir(tempos.last);
        conexao.destroy();
      } on Exception {
        break;
      }
    }
    return tempos.isEmpty ? null : estatisticasDeLatencia(tempos);
  } on Exception {
    return null;
  }
}

Future<_Fase> _medirDownload(Uri servidor, Duration duracao, void Function(double mbps) aoMedir) async {
  final cliente = _novoCliente();
  final abertos = <HttpClientRequest>{};
  final cronometro = Stopwatch()..start();
  var bytes = 0;
  var bytesNoAquecimento = 0;
  var fimDoAquecimento = Duration.zero;
  var acabou = false;
  var limitado = false;
  final aquecimento = Timer(duracao ~/ 8, () {
    bytesNoAquecimento = bytes;
    fimDoAquecimento = cronometro.elapsed;
  });

  Future<void> baixar() async {
    while (!acabou) {
      final pedido = await cliente.getUrl(
        servidor.replace(path: '/__down', queryParameters: {'bytes': '$_blocoDownload'}),
      );
      abertos.add(pedido);
      try {
        pedido.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
        final resposta = await pedido.close();
        if (resposta.statusCode == HttpStatus.tooManyRequests) limitado = true;
        if (resposta.statusCode != HttpStatus.ok) throw HttpException('resposta ${resposta.statusCode}');
        await for (final pedaco in resposta) {
          bytes += pedaco.length;
        }
      } finally {
        abertos.remove(pedido);
      }
    }
  }

  final progresso = _avisarTaxa(cronometro, () => bytes, aoMedir);
  final trabalhos = Future.wait([for (var i = 0; i < _conexoes; i++) _semFalha(baixar())]);
  await Future.any([Future<void>.delayed(duracao), trabalhos]);
  acabou = true;
  progresso.cancel();
  aquecimento.cancel();
  final tempo = cronometro.elapsed - fimDoAquecimento;
  final medidos = bytes - bytesNoAquecimento;
  final total = bytes;
  _encerrar(cliente, abertos);
  await trabalhos;
  if (medidos <= 0 || tempo <= Duration.zero) return (mbps: null, bytes: total, limitado: limitado);
  return (mbps: umaCasa(medidos * 8 / (tempo.inMicroseconds / 1e6) / 1e6), bytes: total, limitado: limitado);
}

Future<_Fase> _medirUpload(Uri servidor, Duration duracao, void Function(double mbps) aoMedir) async {
  final cliente = _novoCliente();
  final abertos = <HttpClientRequest>{};
  final cronometro = Stopwatch()..start();
  final taxas = <double>[];
  var enviados = 0;
  var acabou = false;
  var limitado = false;

  Future<void> enviar() async {
    var bloco = _primeiroBlocoUpload;
    var confirmados = 0;
    Duration? primeiraConfirmacao;
    Duration? ultimaConfirmacao;
    try {
      while (!acabou) {
        final pedido = await cliente.postUrl(servidor.replace(path: '/__up'));
        abertos.add(pedido);
        try {
          pedido.contentLength = bloco;
          pedido.headers.contentType = ContentType.binary;
          final inicio = cronometro.elapsed;
          await pedido.addStream(_zeros(bloco, (tamanho) => enviados += tamanho));
          final resposta = await pedido.close();
          await resposta.drain<void>();
          if (resposta.statusCode == HttpStatus.tooManyRequests) limitado = true;
          if (resposta.statusCode != HttpStatus.ok) throw HttpException('resposta ${resposta.statusCode}');
          final agora = cronometro.elapsed;
          if (primeiraConfirmacao == null) {
            primeiraConfirmacao = agora;
          } else {
            confirmados += bloco;
            ultimaConfirmacao = agora;
          }
          if (agora - inicio < const Duration(seconds: 1)) bloco = min(bloco * 2, _maiorBlocoUpload);
        } finally {
          abertos.remove(pedido);
        }
      }
    } finally {
      final (de, ate) = (primeiraConfirmacao, ultimaConfirmacao);
      if (de != null && ate != null && ate > de) taxas.add(confirmados * 8 / ((ate - de).inMicroseconds / 1e6));
    }
  }

  final progresso = _avisarTaxa(cronometro, () => enviados, aoMedir);
  final trabalhos = Future.wait([for (var i = 0; i < _conexoes; i++) _semFalha(enviar())]);
  await Future.any([Future<void>.delayed(duracao), trabalhos]);
  acabou = true;
  progresso.cancel();
  _encerrar(cliente, abertos);
  await trabalhos;
  final total = enviados;
  if (taxas.isEmpty) return (mbps: null, bytes: total, limitado: limitado);
  return (mbps: umaCasa(taxas.reduce((a, b) => a + b) / 1e6), bytes: total, limitado: limitado);
}

Timer _avisarTaxa(Stopwatch cronometro, int Function() bytes, void Function(double mbps) aoMedir) {
  final amostras = [(cronometro.elapsed, bytes())];
  return Timer.periodic(_intervaloDoProgresso, (_) {
    final agora = (cronometro.elapsed, bytes());
    amostras.add(agora);
    if (amostras.length > 5) amostras.removeAt(0);
    final (desde, base) = amostras.first;
    final segundos = (agora.$1 - desde).inMicroseconds / 1e6;
    if (segundos > 0) aoMedir((agora.$2 - base) * 8 / segundos / 1e6);
  });
}

HttpClient _novoCliente() => HttpClient()
  ..connectionTimeout = _limiteDeConexao
  ..autoUncompress = false;

void _encerrar(HttpClient cliente, Set<HttpClientRequest> abertos) {
  for (final pedido in [...abertos]) {
    pedido.abort();
  }
  cliente.close(force: true);
}

Future<void> _semFalha(Future<void> trabalho) async {
  try {
    await trabalho;
  } catch (_) {
    return;
  }
}

Stream<List<int>> _zeros(int total, void Function(int tamanho) aoEnviar) async* {
  var restante = total;
  while (restante > 0) {
    final tamanho = min(_tamanhoDoPedaco, restante);
    yield tamanho == _tamanhoDoPedaco ? _pedacoDeZeros : Uint8List(tamanho);
    aoEnviar(tamanho);
    restante -= tamanho;
  }
}
