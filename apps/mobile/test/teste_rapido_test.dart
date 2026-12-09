import 'dart:async';

import 'package:acsmobile/contrato/resultado.dart';
import 'package:acsmobile/core/historico_rapido.dart';
import 'package:acsmobile/componentes/velocimetro.dart';
import 'package:acsmobile/telas/teste_rapido.dart';
import 'package:acsmobile/testes/velocidade.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

TesteRapido _teste(DateTime quando, {double? download = 199.1, bool redeMovel = false}) => (
  quando: quando,
  downloadMbps: download,
  uploadMbps: 201.4,
  latenciaMs: 18.4,
  jitterMs: 1.4,
  redeMovel: redeMovel,
);

ResultadoTeste _medido() {
  final agora = DateTime(2026, 11, 29, 21, 5);
  return resultadoDaVelocidade(
    'speed.cloudflare.com',
    (
      downloadMbps: 199.1,
      uploadMbps: 201.4,
      latenciaMs: 18.4,
      jitterMs: 1.4,
      bytesBaixados: 1,
      bytesEnviados: 1,
      conexoes: 4,
      servidorLimitou: false,
    ),
    false,
    agora,
    agora,
  );
}

Widget _tela({
  required Future<ResultadoTeste> Function(UsoDadosMoveis uso, void Function(ProgressoVelocidade) aoProgredir) medir,
  bool emDadosMoveis = false,
  List<TesteRapido> historico = const [],
  List<TesteRapido>? guardados,
}) {
  return MaterialApp(
    home: TelaTesteRapido(
      medir: medir,
      emDadosMoveis: () async => emDadosMoveis,
      lerHistorico: () async => historico,
      guardar: (teste) async {
        guardados?.add(teste);
        return [teste, ...historico];
      },
    ),
  );
}

void main() {
  group('histórico no aparelho', () {
    test('o texto guardado volta com os mesmos números, inclusive os que faltam', () {
      final testes = [_teste(DateTime(2026, 11, 29, 21, 5), redeMovel: true), _teste(DateTime(2026, 11, 28, 8), download: null)];
      final lidos = decodificarTestesRapidos(codificarTestesRapidos(testes));
      expect(lidos, testes);
    });

    test('só os 10 testes mais novos ficam guardados', () {
      var lista = <TesteRapido>[];
      for (var dia = 1; dia <= 12; dia++) {
        lista = comTesteNovo(lista, _teste(DateTime(2026, 11, dia)));
      }
      expect(lista.map((teste) => teste.quando.day), [12, 11, 10, 9, 8, 7, 6, 5, 4, 3]);
    });

    test('texto ausente ou estragado vira lista vazia', () {
      expect(decodificarTestesRapidos(null), isEmpty);
      expect(decodificarTestesRapidos('{não é json'), isEmpty);
      expect(decodificarTestesRapidos('{"quando": "2026-11-29"}'), isEmpty);
      expect(decodificarTestesRapidos('[{"download_mbps": 10}]'), isEmpty);
    });
  });

  testWidgets('mede, mostra os números, guarda e lista os testes anteriores', (tester) async {
    final guardados = <TesteRapido>[];
    await tester.pumpWidget(
      _tela(medir: (_, _) async => _medido(), historico: [_teste(DateTime(2026, 11, 28, 8, 30))], guardados: guardados),
    );
    await tester.pumpAndSettle();
    expect(find.text('Últimos testes'), findsOneWidget);

    await tester.tap(find.text('Iniciar teste'));
    await tester.pumpAndSettle();

    expect(find.text('199 Mbps'), findsOneWidget);
    expect(find.bySemanticsLabel('Download: 199 Mbps'), findsOneWidget);
    expect(find.bySemanticsLabel('Upload: 201 Mbps'), findsOneWidget);
    expect(find.bySemanticsLabel('Ping: 18,4 ms'), findsOneWidget);
    expect(find.bySemanticsLabel('Variação: 1,4 ms'), findsOneWidget);
    expect(find.text('Testes anteriores'), findsOneWidget);
    expect(find.text('28/11 às 08:30'), findsOneWidget);
    expect(find.text('Testar de novo'), findsOneWidget);
    expect(guardados.single.downloadMbps, 199.1);
    expect(guardados.single.redeMovel, isFalse);
  });

  test('o velocímetro dá a mesma fatia do arco a cada trecho entre as marcas', () {
    expect(fracaoDoVelocimetro(-3), 0);
    expect(fracaoDoVelocimetro(0), 0);
    expect(fracaoDoVelocimetro(5), closeTo(1 / 7, 1e-9));
    expect(fracaoDoVelocimetro(30), closeTo(2.5 / 7, 1e-9));
    expect(fracaoDoVelocimetro(100), closeTo(4 / 7, 1e-9));
    expect(fracaoDoVelocimetro(1000), 1);
    expect(fracaoDoVelocimetro(2500), 1);
  });

  testWidgets('durante o teste, mostra o valor de cada fase ao vivo e só libera o botão no fim', (tester) async {
    final fim = Completer<ResultadoTeste>();
    late void Function(ProgressoVelocidade) avisar;
    await tester.pumpWidget(
      _tela(
        medir: (_, aoProgredir) {
          avisar = aoProgredir;
          return fim.future;
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Iniciar teste'));
    await tester.pump();

    expect(find.text('Medindo a velocidade'), findsOneWidget);
    expect(find.text('Não feche o app até terminar.'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);

    avisar((fase: FaseVelocidade.latencia, valor: 12.4));
    await tester.pump();
    expect(find.text('12,4 ms'), findsOneWidget);

    avisar((fase: FaseVelocidade.download, valor: 312.6));
    await tester.pump();
    expect(find.text('313 Mbps'), findsOneWidget);
    expect(find.bySemanticsLabel('Ping: 12,4 ms'), findsOneWidget);

    avisar((fase: FaseVelocidade.upload, valor: 48.25));
    await tester.pump();
    expect(find.text('48,3 Mbps'), findsOneWidget);
    expect(find.bySemanticsLabel('Download: 313 Mbps'), findsOneWidget);

    fim.complete(_medido());
    await tester.pumpAndSettle();
    expect(find.text('Velocidade da internet'), findsOneWidget);
    expect(find.text('199 Mbps'), findsOneWidget);
    expect(find.text('Testar de novo'), findsOneWidget);
  });

  testWidgets('em dados móveis, cancelar o aviso não mede nada', (tester) async {
    var mediu = false;
    await tester.pumpWidget(
      _tela(
        medir: (_, _) async {
          mediu = true;
          return _medido();
        },
        emDadosMoveis: true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Iniciar teste'));
    await tester.pumpAndSettle();
    expect(find.text('Você está usando dados móveis'), findsOneWidget);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(mediu, isFalse);
    expect(find.text('Iniciar teste'), findsOneWidget);
  });

  testWidgets('em dados móveis, confirmar mede avisando o teste e marca o resultado', (tester) async {
    UsoDadosMoveis? usoRecebido;
    final guardados = <TesteRapido>[];
    await tester.pumpWidget(
      _tela(
        medir: (uso, _) async {
          usoRecebido = uso;
          return _medido();
        },
        emDadosMoveis: true,
        guardados: guardados,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Iniciar teste'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fazer o teste'));
    await tester.pumpAndSettle();

    expect(usoRecebido, UsoDadosMoveis.confirmado);
    expect(guardados.single.redeMovel, isTrue);
  });

  testWidgets('download barrado pelo limite do servidor: mostra o aviso e o upload, e guarda', (tester) async {
    final guardados = <TesteRapido>[];
    final agora = DateTime(2026, 12, 1, 2, 10);
    await tester.pumpWidget(
      _tela(
        medir: (_, _) async => resultadoDaVelocidade(
          'speed.cloudflare.com',
          (
            downloadMbps: null,
            uploadMbps: 180.1,
            latenciaMs: 18.8,
            jitterMs: 1.6,
            bytesBaixados: 0,
            bytesEnviados: 1,
            conexoes: 4,
            servidorLimitou: true,
          ),
          false,
          agora,
          agora,
        ),
        guardados: guardados,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Iniciar teste'));
    await tester.pumpAndSettle();

    expect(find.textContaining('limitou as medições da sua rede'), findsOneWidget);
    expect(find.text('180 Mbps'), findsOneWidget);
    expect(find.bySemanticsLabel('Download: — Mbps'), findsOneWidget);
    expect(find.textContaining('Não foi possível medir'), findsNothing);
    expect(guardados.single.uploadMbps, 180.1);
  });

  testWidgets('download e upload barrados pelo limite: mostra o aviso, sem culpar a internet, e não guarda', (tester) async {
    final guardados = <TesteRapido>[];
    await tester.pumpWidget(
      _tela(
        medir: (_, _) async => ResultadoTeste.falha(TipoTeste.velocidade, DateTime.now(), erroLimiteDoServidor),
        guardados: guardados,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Iniciar teste'));
    await tester.pumpAndSettle();

    expect(find.textContaining('limitou as medições da sua rede'), findsOneWidget);
    expect(find.textContaining('Confira se a internet'), findsNothing);
    expect(guardados, isEmpty);
  });

  testWidgets('sem resposta da internet, mostra o erro e não guarda nada', (tester) async {
    final guardados = <TesteRapido>[];
    await tester.pumpWidget(
      _tela(
        medir: (_, _) async => ResultadoTeste.falha(TipoTeste.velocidade, DateTime.now(), 'sem_resposta'),
        guardados: guardados,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Iniciar teste'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Não foi possível medir a velocidade'), findsOneWidget);
    expect(guardados, isEmpty);
    expect(find.text('Iniciar teste'), findsOneWidget);
  });
}
