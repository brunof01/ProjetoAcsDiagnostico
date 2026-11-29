// Código de 6 dígitos desenhado em caixas; um único campo invisível por cima recebe a digitação.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../tema.dart';

class CampoCodigo extends StatefulWidget {
  const CampoCodigo({
    super.key,
    required this.controlador,
    required this.aoMudar,
    required this.aoConcluir,
    this.erro = false,
  });

  final TextEditingController controlador;
  final ValueChanged<String> aoMudar;
  final VoidCallback aoConcluir;
  final bool erro;

  @override
  State<CampoCodigo> createState() => _CampoCodigoState();
}

class _CampoCodigoState extends State<CampoCodigo> {
  final _foco = FocusNode();

  @override
  void initState() {
    super.initState();
    _foco.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _foco.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final digitos = widget.controlador.text;
    final caixaDaVez = _foco.hasFocus ? digitos.length : -1;
    return SizedBox(
      height: 58,
      child: Stack(
        children: [
          Row(
            children: [
              for (var i = 0; i < 6; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _Caixa(
                    digito: i < digitos.length ? digitos[i] : '',
                    daVez: i == caixaDaVez,
                    erro: widget.erro,
                  ),
                ),
              ],
            ],
          ),
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              child: TextField(
                controller: widget.controlador,
                focusNode: _foco,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                showCursor: false,
                enableInteractiveSelection: false,
                textInputAction: TextInputAction.done,
                onChanged: widget.aoMudar,
                onSubmitted: (_) => widget.aoConcluir(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Caixa extends StatelessWidget {
  const _Caixa({required this.digito, required this.daVez, required this.erro});

  final String digito;
  final bool daVez;
  final bool erro;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    final cores = CoresAcs.de(context);
    final corBorda = erro
        ? cores.erro.cor
        : daVez
            ? esquema.onSurface
            : digito.isNotEmpty
                ? corLaranja
                : esquema.outline;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: cores.campo,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: corBorda, width: 2),
      ),
      child: Text(
        digito,
        style: tema.textTheme.headlineSmall?.copyWith(color: esquema.onSurface, fontWeight: FontWeight.w700),
      ),
    );
  }
}
