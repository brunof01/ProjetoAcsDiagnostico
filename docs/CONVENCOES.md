# Convenções do projeto

> Regras de formato que o app, o painel e o banco seguem. As decisões e o motivo de cada uma estão em [`PLANEJAMENTO.md`](PLANEJAMENTO.md), que é a fonte da verdade. Mudanças neste arquivo entram por Pull Request.

## Índice

1. [Contrato de dados](#1-contrato-de-dados)
2. [Comentários no código](#2-comentários-no-código)
3. [Chamadas ao Supabase](#3-chamadas-ao-supabase)

---

## 1. Contrato de dados

O contrato é o formato do JSON que o app envia ao fim de cada teste do diagnóstico. Cada teste vira uma linha na tabela `resultados_teste` (seção 7.1 do planejamento). Os arquivos ficam em [`contracts/`](../contracts):

| Caminho | Conteúdo |
|---|---|
| `contracts/schemas/resultado.v1.schema.json` | Envelope comum a todos os testes |
| `contracts/schemas/dados/<tipo>.v1.schema.json` | Campos de `dados` de cada tipo de teste |
| `contracts/examples/validos/` | Exemplos que precisam passar na validação. São dados de exemplo apenas: endereços de rede local são da faixa privada (`192.168.x.x`), IPs públicos e MACs vêm de faixas reservadas para documentação, e nomes de rede são inventados. Só `8.8.8.8` e `1.1.1.1` são reais, por serem os alvos do ping |
| `contracts/examples/invalidos/` | Exemplos que precisam falhar, um por regra importante |
| `contracts/scripts/validar.mjs` | Confere os exemplos contra os schemas |

Os schemas usam **JSON Schema 2020-12**. Quem usa o contrato:

- **App (Flutter):** monta o JSON de cada teste com o modelo de `apps/mobile/lib/contrato/`. Os testes automáticos (`test/contrato_test.dart`) comparam o que ele gera com os exemplos válidos, e todo teste novo ganha a comparação com o exemplo do seu tipo.
- **Painel (React):** lê os resultados seguindo o schema, tolera campos que não conhece e mostra "não disponível neste aparelho" quando um campo não veio.

### 1.1 Envelope

Todo resultado tem esta forma:

```json
{
  "schema_versao": "1.0",
  "tipo": "latencia",
  "status": "ok",
  "iniciado_em": "2026-10-30T19:30:02Z",
  "concluido_em": "2026-10-30T19:30:12Z",
  "dados": { },
  "erro": { "codigo": "timeout", "mensagem": "texto opcional" }
}
```

| Campo | Obrigatório | Regra |
|---|---|---|
| `schema_versao` | Sim | Versão do contrato usada para montar o JSON. Hoje, `"1.0"` |
| `tipo` | Sim | `aparelho`, `conexao`, `wifi_atual`, `wifi_vizinhas`, `latencia`, `dns`, `ip_publico`, `velocidade`, `traceroute` |
| `status` | Sim | Ver 1.2 |
| `iniciado_em`, `concluido_em` | Sim | Data e hora em ISO 8601, em UTC, com `Z` no final |
| `dados` | Com `ok` e `parcial` | Objeto com os campos do tipo (`schemas/dados/<tipo>.v1.schema.json`) |
| `erro` | Com `erro` | `codigo` (obrigatório, curto, em `snake_case`) e `mensagem` (opcional, para o operador) |

O envelope não aceita campos além desses. Um campo novo no envelope é uma mudança de versão (1.5).

### 1.2 Status

| Status | Quando usar | `dados` | `erro` |
|---|---|---|---|
| `ok` | O teste terminou e trouxe tudo o que devia | Obrigatório, com os campos obrigatórios do tipo | — |
| `parcial` | Parte do teste funcionou (ex.: o download mediu, o upload falhou) | Obrigatório, pode faltar campo | Opcional, explica o que faltou |
| `erro` | O teste falhou e não há resultado aproveitável | Ausente | Obrigatório |
| `nao_suportado` | O aparelho ou o sistema não oferece esse dado (ex.: redes vizinhas no iPhone) | Opcional | — |

Todo tipo de teste aceita `nao_suportado`. O painel trata esse status como "não disponível neste aparelho", e as regras de interpretação ignoram o teste.

### 1.3 Campos de `dados`

**Nomes**
- Em português, `snake_case`, sem acento: `perda_pct`, `tempo_medio_ms`, `suporta_5ghz`.
- A unidade vai no final do nome: `_ms` (milissegundos), `_mbps` (megabits por segundo), `_dbm` (sinal), `_pct` (0 a 100), `_mhz` (frequência). Bytes ficam em `bytes_*`, sempre inteiros.
- Faixa do Wi-Fi é texto: `"2.4"`, `"5"` ou `"6"`.

**Obrigatórios e opcionais**
- Cada schema de tipo lista em `$defs.completo` os campos que precisam vir quando o `status` é `ok`. Todos os outros são opcionais.
- Campos que só o Android entrega são **sempre opcionais**: sinal (`rssi_dbm`), `frequencia_mhz`, `faixa`, `canal`, `link_mbps`, `suporta_5ghz` e as redes vizinhas. O mesmo vale para o que depende de permissão: `ssid` e `bssid` só vêm se a localização for concedida.
- Campo que não foi medido **não é enviado**. Não use `null`, `0` ou `""` para dizer "não sei".

**Campos desconhecidos**
- Em `dados`, campos extras são aceitos, para que um app mais novo não quebre um painel mais antigo. O painel ignora o que não conhece.
- A exceção é o `wifi_vizinhas`: ele não aceita nenhum campo extra (1.4).

### 1.4 Privacidade (LGPD)

- `wifi_vizinhas` guarda só `canal`, `faixa` e `rssi_dbm` de cada rede. **Nome (SSID) e identificador (BSSID) das redes dos vizinhos são proibidos**: o schema rejeita qualquer outro campo, e há um exemplo inválido que garante isso.
- `ssid`, `bssid` e `ip_publico` do próprio cliente são dados pessoais. Aparecem só para o operador e são apagados junto com o diagnóstico em 90 dias.
- O contrato não tem nenhum campo de localização GPS, e não deve ganhar.

### 1.5 Versões

- A versão está no nome do arquivo (`.v1.schema.json`) e no campo `schema_versao`.
- **Não quebra** (continua `1.x`, sem arquivo novo): acrescentar um campo opcional em `dados`, acrescentar um tipo de teste novo (1.6, passo 5), acrescentar um exemplo, melhorar uma descrição.
- **Quebra** (vira `v2`, com arquivos `.v2.schema.json` novos): remover ou renomear um campo, mudar o tipo de um campo, tornar obrigatório um campo que era opcional, remover ou renomear valores de `status` ou `tipo`, acrescentar um campo no envelope.
- Na troca de versão, o painel continua lendo a versão antiga até os diagnósticos dela serem apagados (90 dias).

### 1.6 Como mudar o contrato

1. Altere o schema em `contracts/schemas/` (ou crie a versão nova, se a mudança quebrar).
2. Acrescente ou ajuste os exemplos em `contracts/examples/`: pelo menos um válido mostrando o campo novo e, se houver uma regra nova, um inválido que a teste.
3. Rode a validação:

   ```bash
   cd contracts
   npm install      # só na primeira vez
   npm run validar
   ```

4. Commit com a tag `[DB]`. No PR, diga o que mudou e se o app e o painel já foram ajustados.
5. Um tipo de teste novo exige: o schema em `schemas/dados/`, a entrada no `enum` de `tipo` e no `allOf` do envelope, e exemplos.

---

## 2. Comentários no código

Vale para todo o código e configuração do repositório (Dart, Kotlin, TypeScript, SQL, JSON Schema, `.gitignore`...). A explicação do projeto fica em `docs/`; o código diz só o que não dá para entender pelo nome.

**Use comentário para:**
- **Identificar o arquivo:** uma linha no topo dizendo o que ele faz, quando isso não for óbvio pelo nome e pela pasta.

  ```sql
  -- Estrutura inicial: tabelas operadores, clientes e configuracoes, com RLS e GRANTs explícitos.
  ```

- **Explicar um nome que não se explica sozinho:** uma tabela, função, campo ou configuração cujo nome não deixa claro o que representa ou por que existe.

  ```sql
  comment on table public.configuracoes is 'Dados do provedor exibidos no app. Sempre uma única linha (id = 1).';
  ```

  ```json
  "sdk_int": { "type": "integer", "description": "API level do Android." }
  ```

**Não use comentário para:**
- Dividir o arquivo em seções (`-- ---- Tabelas ----`, `// ===== Helpers =====`).
- Citar decisões ou seções do planejamento (`(D13)`, `ver seção 7.2`). Se o motivo importa, ele vai em `docs/`.
- Repetir o que o nome ou o código já dizem (`-- cria a tabela clientes`, `// incrementa o contador`).
- Explicações longas, histórico de mudanças ou código comentado. O histórico fica no git.

**Também valem como comentário:** `description` em JSON Schema, `comment on` no SQL e docstrings (`///` no Dart, `/** */` no TypeScript). Seguem as mesmas regras.

**Exceção:** comentários gerados por ferramentas (Flutter, Supabase CLI, Vite) ficam como vieram.

---

## 3. Chamadas ao Supabase

Só duas pastas falam com o Supabase (banco, login, Edge Functions e Realtime).

**Painel, em `apps/web/src/lib/`:**
- `supabase.ts`: conexão
- `conta.ts`: login, saída e operador logado
- `clientes.ts`: leitura, busca e ações sobre os clientes
- `sessoes.ts`: código e sessão de diagnóstico
- `dashboard.ts`: diagnósticos do período e último diagnóstico de cada cliente, para o dashboard e a lista de clientes
- `funcoes.ts`: chamada às Edge Functions
- `useTempoReal.ts`: escuta do Realtime

**App, em `apps/mobile/lib/core/`:**
- `supabase.dart`: conexão
- `conta.dart`: login, situação e troca de senha do cliente
- `diagnostico.dart`: resgate do código, início e fim do diagnóstico

Telas e componentes (`paginas/` e `componentes/` no painel, `telas/` no app) chamam as funções dessas pastas e **não** importam o Supabase nem citam nomes de tabelas, colunas, RPCs, Edge Functions ou filtros. As funções devolvem os dados prontos para a tela e, quando algo falha, lançam o erro já com a mensagem para o usuário.
