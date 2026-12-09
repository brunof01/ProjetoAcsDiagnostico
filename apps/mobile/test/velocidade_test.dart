// Teste de velocidade contra um servidor local que imita os endereços __down e __up da Cloudflare.

import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:acsmobile/testes/velocidade.dart';
import 'package:flutter_test/flutter_test.dart';

const _fase = Duration(milliseconds: 400);

Future<HttpServer> _servidor({int statusDoDownload = HttpStatus.ok, int statusDoUpload = HttpStatus.ok}) async {
  final servidor = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  servidor.listen((pedido) async {
    try {
      if (pedido.uri.path == '/__down' && statusDoDownload != HttpStatus.ok) {
        pedido.response.statusCode = statusDoDownload;
      } else if (pedido.uri.path == '/__down') {
        final total = int.parse(pedido.uri.queryParameters['bytes']!);
        pedido.response.contentLength = total;
        for (var enviado = 0; enviado < total; enviado += 65536) {
          pedido.response.add(Uint8List(min(65536, total - enviado)));
          await pedido.response.flush();
        }
      } else {
        await pedido.drain<void>();
        pedido.response.statusCode = statusDoUpload;
      }
      await pedido.response.close();
    } on Exception {
      return;
    }
  });
  addTearDown(() => servidor.close(force: true));
  return servidor;
}

Uri _endereco(HttpServer servidor) => Uri.http('127.0.0.1:${servidor.port}');

Future<Map<String, Object?>> _medir(Uri endereco, {UsoDadosMoveis uso = UsoDadosMoveis.semRedeMovel}) async =>
    (await testarVelocidade(uso: uso, servidor: endereco, duracaoPorFase: _fase)).paraJson();

void main() {
  test('mede download, upload e latência e soma o que passou pela rede', () async {
    final json = await _medir(_endereco(await _servidor()));
    expect(json['status'], 'ok');
    final dados = json['dados']! as Map<String, Object?>;
    expect(dados['servidor'], '127.0.0.1');
    expect(dados['download_mbps'], greaterThan(0));
    expect(dados['upload_mbps'], greaterThan(0));
    expect(dados['latencia_ms'], greaterThanOrEqualTo(0));
    expect(dados['bytes_baixados'], greaterThan(0));
    expect(dados['bytes_enviados'], greaterThan(0));
    expect(dados['conexoes_paralelas'], 4);
    expect(dados['rede_movel_confirmada'], false);
  });

  test('avisa a medida parcial de cada fase, na ordem, enquanto mede', () async {
    final avisos = <ProgressoVelocidade>[];
    await testarVelocidade(servidor: _endereco(await _servidor()), duracaoPorFase: _fase, aoProgredir: avisos.add);
    final fases = avisos.map((aviso) => aviso.fase).toList();
    expect(fases.toSet(), {FaseVelocidade.latencia, FaseVelocidade.download, FaseVelocidade.upload});
    expect(fases.lastIndexOf(FaseVelocidade.latencia), lessThan(fases.indexOf(FaseVelocidade.download)));
    expect(fases.lastIndexOf(FaseVelocidade.download), lessThan(fases.indexOf(FaseVelocidade.upload)));
    expect(avisos.every((aviso) => aviso.valor >= 0), isTrue);
  });

  test('em dados móveis confirmados, o resultado registra a confirmação', () async {
    final json = await _medir(_endereco(await _servidor()), uso: UsoDadosMoveis.confirmado);
    expect((json['dados']! as Map)['rede_movel_confirmada'], true);
  });

  test('upload recusado pelo servidor sai como parcial', () async {
    final json = await _medir(_endereco(await _servidor(statusDoUpload: HttpStatus.internalServerError)));
    expect(json['status'], 'parcial');
    expect(json['erro'], {'codigo': 'upload_falhou'});
    expect((json['dados']! as Map).containsKey('upload_mbps'), isFalse);
  });

  test('download barrado pelo limite do servidor (429) sai como limite_do_servidor, com o upload medido', () async {
    final json = await _medir(_endereco(await _servidor(statusDoDownload: HttpStatus.tooManyRequests)));
    expect(json['status'], 'parcial');
    expect(json['erro'], {'codigo': 'limite_do_servidor'});
    final dados = json['dados']! as Map;
    expect(dados.containsKey('download_mbps'), isFalse);
    expect(dados['upload_mbps'], greaterThan(0));
  });

  test('download recusado por outro motivo continua como download_falhou', () async {
    final json = await _medir(_endereco(await _servidor(statusDoDownload: HttpStatus.internalServerError)));
    expect(json['status'], 'parcial');
    expect(json['erro'], {'codigo': 'download_falhou'});
  });

  test('servidor fora do ar sai como erro, sem dados', () async {
    final servidor = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final endereco = _endereco(servidor);
    await servidor.close(force: true);
    final json = await _medir(endereco);
    expect(json['status'], 'erro');
    expect(json['erro'], {'codigo': 'sem_resposta'});
    expect(json.containsKey('dados'), isFalse);
  });

  test('cliente que pulou a velocidade em dados móveis não gasta nada', () async {
    final json = await _medir(Uri.http('192.0.2.1'), uso: UsoDadosMoveis.recusado);
    expect(json['status'], 'erro');
    expect(json['erro'], {'codigo': 'recusado_rede_movel'});
  });

  test('latência é a mediana, e o jitter, a variação média entre medidas seguidas', () {
    expect(estatisticasDeLatencia([10, 30, 20]), (latencia: 20.0, jitter: 15.0));
    expect(estatisticasDeLatencia([10, 12, 14, 40]), (latencia: 13.0, jitter: 10.0));
    expect(estatisticasDeLatencia([7.25]), (latencia: 7.3, jitter: null));
  });
}
