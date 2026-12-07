// Visual do app (Órbita com as cores Oceano): topo em degradê azul e turquesa, azul nas ações, cantos bem arredondados, nos temas claro e escuro.

import 'package:flutter/material.dart';

/// Azul das ações principais.
const corAzul = Color(0xFF1F6FEB);

/// Turquesa que forma o degradê com o azul.
const corTurquesa = Color(0xFF12B5A5);

/// Tom do topo das telas quando não dá para usar o degradê (fundo de tela inteira, barra do sistema).
const corTopo = Color(0xFF134592);

/// Degradê do topo das telas, do azul ao turquesa, nos tons escuros para o texto branco ter contraste.
const degradeTopo = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [corTopo, Color(0xFF0B7066)],
);

/// Turquesa claro dos ícones e destaques sobre o topo.
const corTurquesaClaro = Color(0xFF5EE6D6);

const corTextoNoTopo = Color(0xFFC6DCEF);

class CorStatus {
  const CorStatus({required this.cor, required this.fundo, required this.borda});

  final Color cor;
  final Color fundo;
  final Color borda;
}

class CoresAcs extends ThemeExtension<CoresAcs> {
  const CoresAcs({
    required this.sucesso,
    required this.alerta,
    required this.erro,
    required this.campo,
    required this.acentoTexto,
  });

  final CorStatus sucesso;
  final CorStatus alerta;
  final CorStatus erro;

  /// Fundo de campos, caixas do código e áreas internas dos cartões.
  final Color campo;

  /// Azul com contraste suficiente para texto sobre o cartão.
  final Color acentoTexto;

  static CoresAcs de(BuildContext context) => Theme.of(context).extension<CoresAcs>() ?? _claro.cores;

  @override
  CoresAcs copyWith({
    CorStatus? sucesso,
    CorStatus? alerta,
    CorStatus? erro,
    Color? campo,
    Color? acentoTexto,
  }) {
    return CoresAcs(
      sucesso: sucesso ?? this.sucesso,
      alerta: alerta ?? this.alerta,
      erro: erro ?? this.erro,
      campo: campo ?? this.campo,
      acentoTexto: acentoTexto ?? this.acentoTexto,
    );
  }

  @override
  CoresAcs lerp(CoresAcs? other, double t) => other == null || t < 0.5 ? this : other;
}

class _Paleta {
  const _Paleta({
    required this.brilho,
    required this.fundo,
    required this.cartao,
    required this.texto,
    required this.textoSecundario,
    required this.contorno,
    required this.borda,
    required this.link,
    required this.desabilitado,
    required this.textoDesabilitado,
    required this.sobreErro,
    required this.cores,
  });

  final Brightness brilho;
  final Color fundo;
  final Color cartao;
  final Color texto;
  final Color textoSecundario;

  /// Contorno de campos e das caixas do código.
  final Color contorno;

  /// Borda de divisórias.
  final Color borda;

  final Color link;

  final Color desabilitado;
  final Color textoDesabilitado;
  final Color sobreErro;
  final CoresAcs cores;
}

const _claro = _Paleta(
  brilho: Brightness.light,
  fundo: Color(0xFFD6DBE5),
  cartao: Color(0xFFFFFFFF),
  texto: Color(0xFF131E35),
  textoSecundario: Color(0xFF4E6573),
  contorno: Color(0xFFB7CBD3),
  borda: Color(0xFFC7D8DD),
  link: Color(0xFF1A5EC8),
  desabilitado: Color(0xFFE2E8EE),
  textoDesabilitado: Color(0xFF66798A),
  sobreErro: Color(0xFFFFFFFF),
  cores: CoresAcs(
    sucesso: CorStatus(cor: Color(0xFF13804A), fundo: Color(0xFFE3F6EA), borda: Color(0xFFBFE8CC)),
    alerta: CorStatus(cor: Color(0xFF9A4F0B), fundo: Color(0xFFFFF1E0), borda: Color(0xFFFFD9AE)),
    erro: CorStatus(cor: Color(0xFFB42318), fundo: Color(0xFFFDECEA), borda: Color(0xFFF7C5BF)),
    campo: Color(0xFFF2F6F9),
    acentoTexto: Color(0xFF1A5EC8),
  ),
);

const _escuro = _Paleta(
  brilho: Brightness.dark,
  fundo: Color(0xFF080F1D),
  cartao: Color(0xFF132036),
  texto: Color(0xFFEDF0F7),
  textoSecundario: Color(0xFF8FAABA),
  contorno: Color(0xFF2A5560),
  borda: Color(0xFF1E444E),
  link: Color(0xFF84B0F4),
  desabilitado: Color(0xFF1E3346),
  textoDesabilitado: Color(0xFF6F8A99),
  sobreErro: Color(0xFF43191B),
  cores: CoresAcs(
    sucesso: CorStatus(cor: Color(0xFF6EE0A0), fundo: Color(0xFF123326), borda: Color(0xFF1F4D33)),
    alerta: CorStatus(cor: Color(0xFFFFB36B), fundo: Color(0xFF3A2410), borda: Color(0xFF5C3A13)),
    erro: CorStatus(cor: Color(0xFFFF9A9A), fundo: Color(0xFF43191B), borda: Color(0xFF6B2A2D)),
    campo: Color(0xFF0F1B2E),
    acentoTexto: Color(0xFF84B0F4),
  ),
);

final temaClaro = _montar(_claro);
final temaEscuro = _montar(_escuro);

ThemeData _montar(_Paleta p) {
  final esquema = ColorScheme.fromSeed(seedColor: corAzul, brightness: p.brilho).copyWith(
    primary: corAzul,
    onPrimary: Colors.white,
    secondary: corTurquesa,
    onSecondary: Colors.white,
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
    headlineLarge: base.textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.8),
    headlineMedium: base.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.6),
    headlineSmall: base.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.4),
    titleLarge: base.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
    titleMedium: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
  );

  return base.copyWith(
    textTheme: textos,
    appBarTheme: const AppBarThemeData(
      backgroundColor: corTopo,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: corAzul,
        foregroundColor: Colors.white,
        minimumSize: const Size(64, 54),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        shape: const StadiumBorder(),
        textStyle: textos.labelLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w700),
        disabledBackgroundColor: p.desabilitado,
        disabledForegroundColor: p.textoDesabilitado,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.texto,
        minimumSize: const Size(64, 52),
        shape: const StadiumBorder(),
        side: BorderSide(color: p.borda, width: 1.5),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.link,
        minimumSize: const Size(48, 48),
        shape: const StadiumBorder(),
        textStyle: textos.labelLarge?.copyWith(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: p.cores.campo,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: _borda(p.contorno, 1.5),
      enabledBorder: _borda(p.contorno, 1.5),
      focusedBorder: _borda(corAzul, 2),
      errorBorder: _borda(p.cores.erro.cor, 1.5),
      focusedErrorBorder: _borda(p.cores.erro.cor, 2),
    ),
    cardTheme: CardThemeData(
      color: p.cartao,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.cartao,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    dividerTheme: DividerThemeData(color: p.borda),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: corAzul),
    extensions: [p.cores],
  );
}

OutlineInputBorder _borda(Color cor, double largura) {
  return OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide(color: cor, width: largura),
  );
}
