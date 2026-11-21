// Visual do app: cores neutras com um azul de destaque, cantos e bordas discretos, nos temas claro e escuro.

import 'package:flutter/material.dart';

class CorStatus {
  const CorStatus({required this.cor, required this.fundo, required this.borda});

  final Color cor;
  final Color fundo;
  final Color borda;
}

class CoresAcs extends ThemeExtension<CoresAcs> {
  const CoresAcs({required this.sucesso, required this.alerta, required this.erro});

  final CorStatus sucesso;
  final CorStatus alerta;
  final CorStatus erro;

  static CoresAcs de(BuildContext context) => Theme.of(context).extension<CoresAcs>() ?? _claro.cores;

  @override
  CoresAcs copyWith({CorStatus? sucesso, CorStatus? alerta, CorStatus? erro}) {
    return CoresAcs(sucesso: sucesso ?? this.sucesso, alerta: alerta ?? this.alerta, erro: erro ?? this.erro);
  }

  @override
  CoresAcs lerp(CoresAcs? other, double t) => other == null || t < 0.5 ? this : other;
}

class _Paleta {
  const _Paleta({
    required this.brilho,
    required this.primaria,
    required this.sobrePrimaria,
    required this.fundo,
    required this.cartao,
    required this.texto,
    required this.textoSecundario,
    required this.contorno,
    required this.borda,
    required this.desabilitado,
    required this.textoDesabilitado,
    required this.sobreErro,
    required this.cores,
  });

  final Brightness brilho;
  final Color primaria;
  final Color sobrePrimaria;
  final Color fundo;
  final Color cartao;
  final Color texto;
  final Color textoSecundario;

  /// Contorno de campos e das caixas do código.
  final Color contorno;

  /// Borda de cartões e divisórias.
  final Color borda;

  final Color desabilitado;
  final Color textoDesabilitado;
  final Color sobreErro;
  final CoresAcs cores;
}

const _claro = _Paleta(
  brilho: Brightness.light,
  primaria: Color(0xFF2B64D3),
  sobrePrimaria: Color(0xFFFFFFFF),
  fundo: Color(0xFFF6F6F7),
  cartao: Color(0xFFFFFFFF),
  texto: Color(0xFF18181B),
  textoSecundario: Color(0xFF52525B),
  contorno: Color(0xFFA1A1AA),
  borda: Color(0xFFE4E4E7),
  desabilitado: Color(0xFFE4E4E7),
  textoDesabilitado: Color(0xFF71717A),
  sobreErro: Color(0xFFFFFFFF),
  cores: CoresAcs(
    sucesso: CorStatus(cor: Color(0xFF15803D), fundo: Color(0xFFF0FDF4), borda: Color(0xFFBBF7D0)),
    alerta: CorStatus(cor: Color(0xFFB45309), fundo: Color(0xFFFFFBEB), borda: Color(0xFFFDE68A)),
    erro: CorStatus(cor: Color(0xFFB91C1C), fundo: Color(0xFFFEF2F2), borda: Color(0xFFFECACA)),
  ),
);

const _escuro = _Paleta(
  brilho: Brightness.dark,
  primaria: Color(0xFF8AB4F8),
  sobrePrimaria: Color(0xFF0B1B3A),
  fundo: Color(0xFF121212),
  cartao: Color(0xFF1C1C1F),
  texto: Color(0xFFF4F4F5),
  textoSecundario: Color(0xFFA1A1AA),
  contorno: Color(0xFF6B6B73),
  borda: Color(0xFF2E2E33),
  desabilitado: Color(0xFF2E2E33),
  textoDesabilitado: Color(0xFF8E8E96),
  sobreErro: Color(0xFF450A0A),
  cores: CoresAcs(
    sucesso: CorStatus(cor: Color(0xFF86EFAC), fundo: Color(0xFF0F2418), borda: Color(0xFF1F4D33)),
    alerta: CorStatus(cor: Color(0xFFFCD34D), fundo: Color(0xFF2A2210), borda: Color(0xFF5C4813)),
    erro: CorStatus(cor: Color(0xFFFCA5A5), fundo: Color(0xFF2A1517), borda: Color(0xFF5C2427)),
  ),
);

final temaClaro = _montar(_claro);
final temaEscuro = _montar(_escuro);

ThemeData _montar(_Paleta p) {
  final esquema = ColorScheme.fromSeed(seedColor: p.primaria, brightness: p.brilho).copyWith(
    primary: p.primaria,
    onPrimary: p.sobrePrimaria,
    error: p.cores.erro.cor,
    onError: p.sobreErro,
    surface: p.cartao,
    onSurface: p.texto,
    onSurfaceVariant: p.textoSecundario,
    outline: p.contorno,
    outlineVariant: p.borda,
  );
  final base = ThemeData(colorScheme: esquema, scaffoldBackgroundColor: p.fundo);
  final textos = base.textTheme.copyWith(
    headlineMedium: base.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w500),
    headlineSmall: base.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w500),
    titleLarge: base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w500),
  );

  return base.copyWith(
    textTheme: textos,
    appBarTheme: AppBarThemeData(
      backgroundColor: p.fundo,
      foregroundColor: p.texto,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: textos.labelLarge?.copyWith(fontSize: 16),
        disabledBackgroundColor: p.desabilitado,
        disabledForegroundColor: p.textoDesabilitado,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: p.cartao,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: _borda(p.contorno, 1),
      enabledBorder: _borda(p.contorno, 1),
      focusedBorder: _borda(p.primaria, 2),
      errorBorder: _borda(p.cores.erro.cor, 1),
      focusedErrorBorder: _borda(p.cores.erro.cor, 2),
    ),
    cardTheme: CardThemeData(
      color: p.cartao,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: p.borda)),
    ),
    dialogTheme: DialogThemeData(backgroundColor: p.cartao),
    extensions: [p.cores],
  );
}

OutlineInputBorder _borda(Color cor, double largura) {
  return OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide(color: cor, width: largura),
  );
}
