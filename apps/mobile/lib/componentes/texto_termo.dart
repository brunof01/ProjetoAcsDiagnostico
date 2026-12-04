// Texto do termo de uso, numa caixa: aparece para aceite no primeiro acesso e para consulta a partir da tela inicial.

import 'package:flutter/material.dart';

import '../tema.dart';

const _texto = '''Este app ajuda o suporte do seu provedor de internet a encontrar problemas na sua conexão Wi-Fi.

Quais dados são usados: seu nome e CPF identificam a sua conta. No diagnóstico com código, o app envia ao suporte dados da conexão (velocidade, latência, perda de pacotes, DNS e IP público), da sua rede Wi-Fi (nome, sinal, faixa e canal) e do aparelho (modelo e versão do sistema). Das redes vizinhas, só são usados o canal, a faixa e a intensidade do sinal, nunca o nome. A sua localização não é guardada.

Para quê: somente para o atendimento de suporte técnico.

Quem vê: apenas a equipe de suporte do seu provedor.

Por quanto tempo: os resultados de cada diagnóstico são apagados automaticamente depois de 90 dias.

Exclusão: para apagar a sua conta e todos os diagnósticos, fale com o seu provedor.

O teste rápido de velocidade fica só no seu celular e não é enviado.''';

class TextoTermo extends StatelessWidget {
  const TextoTermo({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: CoresAcs.de(context).campo, borderRadius: BorderRadius.circular(18)),
      child: Text(_texto, style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.5)),
    );
  }
}
