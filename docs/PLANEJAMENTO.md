# Planejamento — Diagnóstico de Conectividade de Host

> Documento de planejamento (sem código de aplicação). Versão 2.14 — 08/12/2026, com as decisões D1 a D50, o Supabase de desenvolvimento configurado (seção 11) e o fluxo de trabalho em equipe (seção 12).
> **Este arquivo é versionado em `docs/PLANEJAMENTO.md` e é a fonte da verdade do projeto.** Mudanças entram por Pull Request, como qualquer código.
> Limites de planos gratuitos foram consultados em outubro/2026 e **mudam com frequência**: confira sempre a página oficial antes de usar.

## Resumo do projeto

O suporte técnico de um provedor de internet enxerga o roteador do cliente (via TR-069), mas **não enxerga o trecho roteador → celular**, que é onde nasce boa parte das reclamações ("está lento", "está travando"). Este projeto cria uma ponte de diagnóstico entre o celular do cliente e o operador do suporte.

| Parte | Quem usa | O que faz |
|---|---|---|
| **App Android (Flutter)** | Cliente do provedor | Login com CPF e senha. **Teste rápido** de velocidade com resultado na tela. **Diagnóstico com código**: o cliente digita o código de 6 dígitos que o operador passou, o app roda a bateria de testes e envia os resultados. |
| **Painel web (React)** | Operador do suporte | Cadastra clientes (CPF + nome, com senha temporária), reseta senhas, gera o código, acompanha os resultados chegando ao vivo e consulta o histórico num dashboard simples. |
| **Supabase** | (infraestrutura) | Banco de dados, login, regras de acesso, tempo real e pequenas funções de servidor. Faz o papel do "Servidor" do documento original, sem você precisar programar ou hospedar um servidor. |

**Contexto:** projeto de ideia desenvolvido na UniSENAI, pensado para a IXC. As contas são do próprio desenvolvedor, nos planos gratuitos. Se a IXC adotar a ideia, a entrega é o código-fonte e ela migra para a infraestrutura dela.

**Fora do escopo:** compilar e testar no iOS (o código fica preparado para ele, D39), integração com o sistema da IXC (API, webhooks, TR-069), vários provedores no mesmo sistema.

---

## Decisões registradas

| # | Tema | Decisão |
|---|---|---|
| D1 | Natureza do projeto | Projeto de ideia; contas próprias e gratuitas; se a IXC adotar, entrega do código-fonte |
| D2 | Provedores | Um provedor por instalação (um projeto Supabase) |
| D3 | Repositório | Monorepo |
| D4 | Painel web | React + Vite + TypeScript |
| D5 | iOS | Sem iOS por enquanto; só Android |
| D6 | Login por CPF | CPF convertido em e-mail interno + Supabase Auth |
| D7 | Armazenamento do CPF | Só dígitos, validado, mascarado no painel |
| D8 | Senha temporária | 8 caracteres, sem letras/números ambíguos |
| D9 | Validade da senha temporária | 72 horas |
| D10 | Troca no primeiro acesso | Marca no servidor (tabela `clientes`) + Edge Function `trocar-senha` |
| D11 | Regras da nova senha | Mínimo 8 caracteres; diferente da temporária e do CPF |
| D12 | Tentativas de senha | Limite por IP do Supabase, reduzido |
| D13 | Contas de operador | Criadas manualmente no Supabase; todos com o mesmo nível |
| D14 | Cadastro do cliente | CPF + nome |
| D15 | Exibição da senha temporária | Mostrada uma vez, com botão copiar |
| D16 | Ações na ficha | Resetar senha, bloquear/desbloquear, editar nome (CPF não é editável) |
| D17 | Teste rápido | Exige login (todo o app fica atrás do login) |
| D18 | Teste rápido no histórico | Não; fica só no aparelho |
| D19 | Sessão no app | Mantém logado; "esqueci a senha" orienta a contatar o provedor |
| D20 | Vínculo do código | Código gerado para um cliente específico |
| D21 | Código × pedido automático | Manter o código |
| D22 | Regras do código | 10 min; vale para um atendimento e pode ser digitado de novo até o cliente tocar em Iniciar (5 min após conectar); 5 erros invalidam; novo código cancela o anterior |
| D23 | Onde gerar o código | Botão na ficha do cliente, no painel |
| D24 | Consentimento | Termo aceito no primeiro acesso e disponível para leitura na tela inicial do app + tela de início em cada diagnóstico |
| D25 | Testes do MVP | Base + detalhes de Wi-Fi; traceroute como pendência pós-MVP (revisto na D48) |
| D26 | Latência | TCP/HTTP + ping ICMP |
| D27 | Servidor do teste de velocidade | Cloudflare (sem servidor no provedor) |
| D28 | Rede móvel | Avisar e pedir confirmação antes do teste de velocidade |
| D29 | Permissão de localização | Pedir no diagnóstico, com explicação; se negar, segue sem dados de Wi-Fi |
| D30 | Envio dos resultados | Um teste por vez, assim que termina, com nova tentativa se falhar |
| D31 | Tempo real | Supabase Realtime (Postgres Changes) |
| D32 | Interpretação | Regras simples no painel web |
| D33 | Dashboard | Início (o dashboard, com todos os clientes ou um só, em todos os períodos, nos últimos 7, 30 ou 90 dias ou nos dias escolhidos no calendário) + Diagnósticos (em andamento e histórico, com o mesmo filtro de período e cliente do Início) + lista de clientes com o último diagnóstico de cada um + ficha do cliente com histórico + sessão ao vivo |
| D34 | Comparar diagnósticos | Fora do MVP |
| D35 | Hospedagem do painel | Cloudflare desde o início, conectada ao repositório |
| D36 | Distribuição do app | Cabo para desenvolver + APK direto para testadores |
| D37 | Retenção | 90 dias, com limpeza automática |
| D38 | Exclusão de cliente | Botão no painel que apaga a conta e os diagnósticos |
| D39 | Preparação para iOS | Sem compilar no iOS, mas com o código organizado para ele (seção 4.5) |
| D40 | Alvo da latência até a internet | 8.8.8.8 (Google) + 1.1.1.1 (Cloudflare) |
| D41 | Repositório existente | Transformar `ProjetoAcsDiagnosticoMobile` no monorepo, movendo o Flutter para `apps/mobile` (seção 8.1) |
| D42 | Componentes do painel | Mantine: formulários, tabelas, janelas e avisos prontos, sem Tailwind e sem copiar componentes para o repositório |
| D43 | Visual do app e do painel | Visual "Órbita" com as cores "Oceano" (escolhidas pela equipe em 06/12/2026), o mesmo no app e no painel: degradê do azul (`#1F6FEB`) ao turquesa (`#12B5A5`) no topo das telas e na doca do painel, com anéis decorativos, azul nas ações, cartões e botões bem arredondados, temas claro (fundo azulado com um tom de cinza) e escuro. A marca é o Wi-Fi branco sobre o degradê no ícone do app e do painel; nas telas, o quadrado branco com o Wi-Fi azul. Fonte do sistema (Roboto) no app e Sora no painel. No app, o topo é compacto e recolhe quando o teclado abre, para o formulário caber inteiro na tela; ao abrir o app, o ícone da abertura do Android sobe até a marca do topo e o cartão entra por baixo |
| D44 | Tema claro e escuro | No app e no painel: começa igual ao tema do sistema; a pessoa escolhe Claro ou Escuro, e a escolha fica guardada no aparelho ou no navegador |
| D45 | Fim do diagnóstico no app | Só a confirmação de que terminou e de que o provedor recebeu os resultados; sem resumo nem interpretação para o cliente (a interpretação fica no painel, D32) |
| D46 | Contrato no app | Modelo Dart do resultado escrito à mão e conferido por testes automáticos contra `contracts/examples/`, sem validar JSON Schema dentro do app; o banco recusa tipo, status e tamanho fora do contrato |
| D47 | Verificação automática dos PRs | GitHub Actions roda `flutter analyze` e `flutter test` do app, lint e build do painel e a validação do contrato em todo PR para a `dev`, dentro da cota grátis do GitHub. No repositório privado do plano Free a verificação não pode ser obrigatória: PR com ✗ não é mergeado por combinado da equipe |
| D48 | Traceroute no MVP | Entra no diagnóstico, até 8.8.8.8, porque a IXC o lista entre os testes principais. Pings de alcance limitado (1 a 20 saltos) em paralelo e um ping direto a cada roteador descoberto, em cerca de 5 s; cada salto guarda só número, IP e tempo |
| D49 | Gráficos do painel | Barras simples em CSS e, no dashboard do Início, linhas e colunas desenhadas em SVG, sem biblioteca de gráficos (a Recharts pesaria uns 100 KB a mais para o que o CSS e o SVG já resolvem) |
| D50 | Identificador do app | `dev.acsdiag.app`, trocado antes dos testes em vários aparelhos (e não na Etapa 5), porque depois de instalado nos celulares dos testadores a troca vira um app novo |

---

## Arquitetura do MVP

```mermaid
flowchart LR
  subgraph CEL["Celular do cliente"]
    APP["App Android (Flutter)<br/>login CPF + senha<br/>teste rápido / diagnóstico"]
  end
  subgraph SB["Supabase (plano gratuito)"]
    AUTH["Auth<br/>clientes e operadores"]
    DB[("Postgres<br/>tabelas + RLS + RPCs")]
    RT["Realtime<br/>WebSocket gerenciado"]
    EF["Edge Functions<br/>criar, resetar, bloquear,<br/>excluir cliente, trocar senha"]
  end
  subgraph OPS["Suporte do provedor"]
    WEB["Painel React<br/>hospedado na Cloudflare"]
  end
  CF["Cloudflare<br/>teste de velocidade, IP público,<br/>ping 1.1.1.1"]
  GG["Google<br/>ping 8.8.8.8"]

  APP -->|"HTTPS: login"| AUTH
  APP -->|"HTTPS: código, resultados"| DB
  APP -->|"HTTPS: trocar senha"| EF
  APP -->|"download / upload, ping"| CF
  APP -->|"ping"| GG
  WEB -->|"HTTPS: login do operador"| AUTH
  WEB -->|"HTTPS: gestão de clientes"| EF
  WEB -->|"HTTPS: gerar código, histórico"| DB
  DB -->|"novo resultado"| RT
  RT -->|"WebSocket: resultados ao vivo"| WEB
```

**Em uma frase:** o app grava cada resultado no Supabase pela internet do celular; o Supabase avisa o painel na hora pelo Realtime; o painel é um site estático publicado de graça na Cloudflare. Nenhuma parte depende do seu PC estar ligado.

---

## 1. Comunicação entre o app e o painel

### 1.1 Conceitos do zero

**HTTP (o modelo "pergunta e resposta").** Toda conversa começa pelo cliente: ele pede (`GET /resultados`), o servidor responde, e acabou. O servidor **nunca** manda algo por iniciativa própria. Analogia: carta — você só recebe resposta se escrever primeiro.

**WebSocket (o modelo "ligação telefônica").** Começa como uma requisição HTTP comum com um cabeçalho especial (`Upgrade: websocket`). Se o servidor aceita, responde `101 Switching Protocols` e, a partir daí, a **mesma conexão fica aberta**, e os dois lados podem mandar mensagens a qualquer momento. É ideal para "o painel recebe dados assim que chegam".

- **Precisa de servidor rodando o tempo todo?** Sim. Alguém precisa manter as conexões abertas. Um site estático não consegue, e servidores gratuitos que "dormem" (ex.: Render) derrubam as conexões.
- **Diferença prática:** HTTP é sob demanda; WebSocket é conexão persistente nos dois sentidos, e o código precisa tratar reconexão (Wi-Fi caiu, aba em segundo plano).

**SSE — Server-Sent Events.** Mantém uma conexão HTTP aberta, mas **só o servidor envia**. O navegador tem suporte nativo com reconexão automática. Também exige servidor sempre ligado.

**Polling.** O painel pergunta de tempos em tempos ("chegou algo novo?"). Simples, mas tem atraso igual ao intervalo e gasta requisições à toa.

**MQTT.** Protocolo de publicar/assinar usado em IoT, através de um *broker*. Exagero para este caso: exigiria contratar ou hospedar o broker.

**Supabase Realtime.** É um servidor WebSocket **que o Supabase opera para você**. O Supabase não é só o banco; é um pacote de serviços em volta de um Postgres:

| Serviço do Supabase | O que faz neste projeto |
|---|---|
| **Postgres** | Guarda clientes, sessões e resultados |
| **API automática** | App e painel leem e gravam sem você escrever um backend |
| **Auth** | Login do cliente (CPF) e do operador |
| **Realtime** | Avisa o painel na hora em que um resultado chega |
| **Edge Functions** | Pequenas funções no servidor (criar cliente, resetar senha) |

### 1.2 Comparação

| Opção | Como o painel recebe | Tempo real | Servidor próprio? | Complexidade | Encaixe |
|---|---|---|---|---|---|
| HTTP simples | Operador clica "atualizar" | Não | Não | Muito baixa | Ruim: o operador não vê chegando |
| Polling (3 s) | Consulta periódica | Quase | Não | Baixa | Plano B |
| WebSocket próprio | Push do servidor | Sim | **Sim, sempre ligado** | Alta | Exige servidor pago |
| SSE próprio | Push mão única | Sim | **Sim, sempre ligado** | Média | Mesmo problema |
| **Supabase Realtime** | Push via WebSocket gerenciado | Sim | **Não** | Baixa | **Escolhido (D31)** |
| MQTT | Assinatura de tópico | Sim | Broker externo | Média–alta | Exagero |

### 1.3 Como fica no projeto

1. Cada teste concluído no app vira **uma linha** na tabela `resultados_teste`, gravada assim que o teste termina (D30). Isso é durável: se o painel recarregar, nada se perde.
2. **Configuração do Realtime:** uma linha de SQL liga a tabela no Realtime (`alter publication supabase_realtime add table resultados_teste;`). As regras de acesso (RLS) valem também aqui: o painel só recebe linhas que o operador logado pode ler.
3. **No painel:** ao abrir uma sessão, carrega o que já existe e depois escuta as novas linhas daquela sessão. Ao reconectar, busca de novo o que faltou.
4. **Plano B:** se o Realtime der problema, trocar a escuta por polling de 3 s. Como os dados já estão no banco, a troca é pequena.

A documentação do Supabase aponta o modo **Broadcast** como o mais indicado para escala. Para o MVP, o modo Postgres Changes é mais simples e suficiente; a troca fica nas pendências.

---

## 2. Autenticação e cadastro de clientes

### 2.1 Como o login por CPF funciona

O Supabase Auth guarda senhas com hash, emite e renova tokens e fornece o `auth.uid()` usado nas regras de acesso. Ele só aceita **e-mail ou telefone** como identificador, então o CPF é convertido num **e-mail interno** que o cliente nunca vê (D6):

`123.456.789-00` → `12345678900@clientes.acsdiag.local`

Cada usuário tem um **papel** (`cliente` ou `operador`) gravado no `app_metadata`, que só o servidor consegue alterar.

**Configurações do Supabase Auth:**
- Confirmação de e-mail **desligada** (nenhum e-mail é enviado; o domínio interno nunca é usado de verdade). Testar no primeiro dia se o Supabase aceita o domínio escolhido.
- Cadastro público **desligado** ("Allow new users to sign up"): só o painel cria contas, via Edge Function.
- Login anônimo **desligado**.
- Senha mínima de **8 caracteres** (D11), sem exigência de tipos de caractere.
- **Require current password when updating** ligado: quem tiver só a sessão do cliente não troca a senha sem saber a atual. A Edge Function `trocar-senha` usa a API de administração e não é afetada; por isso ela só aceita a troca enquanto houver troca pendente (`deve_trocar_senha`), ou seja, no primeiro acesso ou depois de um reset.
- Limite de tentativas de login por IP **reduzido** (D12). O padrão do Supabase é 150 requisições a cada 5 minutos por IP; sugestão: 30.

### 2.2 Cadastro e primeiro acesso

```mermaid
sequenceDiagram
  autonumber
  actor Op as Operador
  participant W as Painel Web
  participant EF as Edge Function
  participant AU as Supabase Auth
  participant DB as Postgres
  participant A as App Android
  actor C as Cliente

  Op->>W: Cadastrar cliente (CPF + nome)
  W->>EF: criar-cliente(cpf, nome)
  EF->>EF: valida o CPF e gera a senha temporária
  EF->>AU: cria o usuário com o e-mail interno
  EF->>DB: grava em clientes (deve trocar senha, expira em 72 h)
  EF-->>W: senha temporária (mostrada uma vez)
  Op->>C: Informa a senha por telefone ou WhatsApp
  C->>A: CPF + senha temporária
  A->>AU: login
  AU-->>A: sessão
  A->>DB: rpc meu_status()
  DB-->>A: deve trocar senha + termo pendente
  A->>C: Termo de uso (passo 1 de 2)
  C->>A: Aceita o termo
  A->>C: Nova senha (passo 2 de 2)
  C->>A: Cria a nova senha
  A->>EF: trocar-senha(nova senha)
  EF->>AU: atualiza a senha
  EF->>DB: desliga a marca e registra o aceite do termo
  A->>C: Tela inicial
```

### 2.3 Regras

| Regra | Como funciona |
|---|---|
| **Senha temporária** (D8, D9) | 8 caracteres sem ambíguos (sem 0/O, 1/l/I), ex.: `K7M4P9QX`. Vale 72 h. Expirada, o app mostra "senha expirada, entre em contato com o provedor" e o operador gera outra. |
| **Exibição** (D15) | Aparece uma única vez no painel, com botão copiar. O sistema não guarda a senha legível. |
| **Troca obrigatória** (D10) | A marca `deve_trocar_senha` fica na tabela `clientes`, não no token. Assim o banco recusa diagnósticos **na hora**, mesmo que o app ainda tenha um token antigo (que só expira em até 1 h). |
| **Nova senha** (D11) | De 8 a 72 caracteres (72 é o limite do Auth); diferente da temporária e do CPF. Conferido na Edge Function `trocar-senha`. A troca de senha encerra todas as sessões do cliente no Auth (comportamento do próprio Supabase), por isso o app entra de novo com a senha nova logo depois da troca. |
| **Esqueci a senha** (D19) | O app mostra "Entre em contato com seu provedor" e o telefone do provedor, que fica na tabela `configuracoes`. |
| **Sessão no app** (D19) | O cliente continua logado até tocar em "Sair". |
| **Login recusado** | O app e o painel mostram a mesma mensagem para qualquer recusa ("CPF ou senha incorretos"), inclusive conta bloqueada: o Supabase Auth acusa a conta bloqueada antes de conferir a senha, e uma mensagem própria revelaria quais CPFs são clientes. Os avisos de acesso bloqueado e de senha expirada só aparecem depois de um login com a senha certa (via `meu_status`). |

### 2.4 Ações na ficha do cliente (D16, D38)

| Ação | O que acontece por trás |
|---|---|
| **Resetar senha** | Gera nova senha temporária, religa a marca de troca obrigatória e encerra as sessões do app do cliente. Como o token que o app já tem vale por até 1 h, a `trocar-senha` confere no Auth se a sessão ainda existe antes de aceitar a troca: um aparelho desconectado pelo reset não consegue criar uma senha nova. |
| **Bloquear / desbloquear** | Bloqueia login e renovação de sessão no Supabase Auth e marca `ativo = não`. O histórico é mantido. |
| **Editar nome** | Atualiza o nome. O **CPF não é editável**: se foi digitado errado, exclui e cadastra de novo. |
| **Excluir cliente** | Apaga a conta e todos os diagnósticos dele (direito de exclusão da LGPD). Pede confirmação na própria tela. |

Todas essas ações usam a chave mestra do Supabase (`service_role`), por isso rodam em **Edge Functions** e nunca no navegador.

### 2.5 Contas de operador (D13)

Criadas manualmente no painel do Supabase, com papel `operador`. Todos os operadores têm o mesmo nível de acesso. Login do operador por e-mail e senha.

---

## 3. Código de 6 dígitos e sessão de diagnóstico

### 3.1 Ciclo de vida da sessão

```mermaid
stateDiagram-v2
  [*] --> aguardando: operador gera o código
  aguardando --> conectado: cliente digita o código certo
  aguardando --> expirado: 10 min sem uso
  aguardando --> cancelado: operador gerou outro código
  aguardando --> invalidado: 5 tentativas erradas
  conectado --> conectado: cliente digita o mesmo código de novo
  conectado --> em_execucao: cliente toca em Iniciar
  conectado --> expirado: 5 min sem iniciar
  conectado --> cancelado: operador gerou outro código
  em_execucao --> concluido: app finaliza
  em_execucao --> interrompido: sem dados por 3 min
  em_execucao --> cancelado: operador gerou outro código
  concluido --> [*]
  expirado --> [*]
  cancelado --> [*]
  invalidado --> [*]
  interrompido --> [*]
```

### 3.2 Regras (D20, D21, D22)

| Regra | Como funciona |
|---|---|
| **Vínculo com o cliente** | O operador gera o código **na ficha do cliente**. Só esse cliente, logado, consegue usá-lo. |
| **Geração** | Função no banco (RPC `gerar_codigo`) com número aleatório criptograficamente seguro, com zeros à esquerda (`004217`). |
| **Validade** | 10 minutos. Um job agendado (`pg_cron`) marca os vencidos como `expirado`. |
| **Um atendimento por código** | O primeiro resgate muda o status de `aguardando` para `conectado` numa operação só. Enquanto o cliente não toca em Iniciar, ele pode digitar o mesmo código de novo (se sair da tela, por exemplo), dentro dos 5 min contados do primeiro resgate, que não renovam. Depois do Iniciar, o código não vale mais. |
| **Tentativas** | Cada código errado soma 1 na sessão; na 5ª, o código é invalidado e o operador gera outro. O resgate errado responde vazio em vez de erro, porque um erro desfaria a contagem junto. |
| **Uma sessão por vez** | Gerar um novo código cancela a sessão ativa anterior do mesmo cliente, mesmo já conectada ou em execução, para o operador sempre conseguir recomeçar (se o app travar, por exemplo). Um índice único no banco garante no máximo uma sessão ativa por cliente. |
| **Resposta ao app** | Só o `sessao_id` e a lista de testes. Erros sempre genéricos: "Código inválido ou expirado". |

**Por que o risco de adivinhação é baixo:** como o código só funciona para o cliente dono dele, um atacante teria que estar logado com o CPF e a senha do próprio cliente. Acertar o código não dá acesso a nada além de enviar dados para aquele atendimento.

### 3.3 Fluxo completo

```mermaid
sequenceDiagram
  autonumber
  actor Op as Operador
  participant W as Painel Web
  participant DB as Supabase (Postgres + RPC)
  participant R as Realtime
  participant A as App Android
  actor C as Cliente

  Op->>W: Ficha do cliente → Gerar código
  W->>DB: rpc gerar_codigo(cliente_id)
  DB-->>W: código 482913, expira em 10 min
  W->>R: escuta as mudanças da sessão
  Op->>C: Abra o app e digite 482913
  C->>A: Diagnóstico com código → digita ou cola 482913 (o app conecta sozinho no 6º dígito)
  A->>DB: rpc resgatar_codigo(482913, dados do aparelho)
  alt código certo, do próprio cliente, dentro do prazo
    DB-->>A: sessao_id + lista de testes
    DB-->>R: sessão = conectado
    R-->>W: conectado + modelo do aparelho
    A->>C: Tela de início (o que será coletado, duração)
    C->>A: Iniciar
    A->>DB: rpc iniciar_diagnostico(sessao_id)
    loop cada teste
      A->>A: executa o teste
      A->>DB: grava em resultados_teste
      DB-->>R: novo resultado
      R-->>W: cartão aparece ao vivo
    end
    A->>DB: rpc finalizar_diagnostico(sessao_id)
    R-->>W: concluído
    W->>Op: Resultados + interpretações
  else código errado
    DB-->>A: erro genérico (na 5ª tentativa o código é invalidado)
    A->>C: Código inválido. Confira com o atendente.
  end
```

### 3.4 Tela de início do diagnóstico (D24)

Não é um segundo termo jurídico. É a tela de "pronto para começar", que:
1. Diz o que vai ser coletado e quem vai ver ("os resultados vão para o atendimento em andamento com o seu provedor").
2. Avisa que leva cerca de 1 minuto, que o app não deve ser fechado e que o teste de velocidade consome dados.
3. Tem o botão **Iniciar**, que é a confirmação do cliente.

O termo de uso completo é aceito uma única vez, no primeiro acesso. Depois disso, o cliente pode relê-lo quando quiser pelo link "Termo de uso" da tela inicial do app. O reset da senha não pede o aceite de novo, porque não muda o uso dos dados; um novo aceite faz sentido quando o texto do termo mudar.

---

## 4. Teste de velocidade e diagnóstico de rede

### 4.1 Como o teste de velocidade funciona

O teste **roda no celular**, e o celular envia só o resultado para o Supabase. Mas todo teste de velocidade precisa de duas pontas: o **celular** e um **servidor** que manda e recebe os dados de teste. Os dados sempre passam pela rede do provedor no caminho:

```text
Celular → Wi-Fi → roteador → rede do provedor → internet → servidor do teste
```

1. **Latência:** 10 conexões TCP rápidas ao servidor; a latência é a mediana do tempo de conexão, e a variação média entre medidas seguidas é o **jitter**. Só o tempo de rede entra na conta, sem o processamento do servidor.
2. **Download:** o celular baixa por 8 s em 4 conexões paralelas e divide os bytes recebidos pelo tempo, sem contar o primeiro segundo, em que a conexão ainda está acelerando.
3. **Upload:** 4 conexões enviam por 8 s blocos que crescem conforme a rede aguenta; só conta o que o servidor confirmou ter recebido.
4. **Resultado:** o celular envia só os números (ex.: "download 280 Mbit/s, upload 95 Mbit/s, latência 12 ms") num JSON pequeno.

**Consumo de dados:** depende da velocidade. Numa conexão de 400 Mbit/s, o teste completo gasta perto de 650 MB; a 50 Mbit/s, de 60 a 100 MB, conforme o upload. Em rede móvel, o app avisa e pede confirmação, com opção de pular (D28).

**A medição roda fora da linha de execução da tela** (um *isolate* do Dart). Contar centenas de megabits por segundo ocupa bastante o processador do celular; dividindo a linha com as animações da tela, o resultado saía menor que a rede de verdade, e a latência pegava atrasos do desenho da tela.

**Velocímetro ao vivo no teste rápido:** enquanto mede, o *isolate* manda à tela uma medida parcial a cada 250 ms: o tempo de cada conexão na latência e a taxa do último segundo no download e no upload. A tela move o ponteiro de um velocímetro de 0 a 1000 Mbit/s em escala não linear (0, 5, 10, 50, 100, 250, 500 e 1000, com a mesma fatia do arco entre duas marcas, para as velocidades baixas não ficarem espremidas). As parciais servem só para a tela; o resultado final e o contrato não mudam.

**Use a versão release para testes reais:** a versão de debug do app é mais lenta e pode distorcer a medição (num teste em 29/11/2026, o mesmo celular mediu cerca de 110 Mbit/s em debug e 200 Mbit/s em release).

**Comparação com o site da Cloudflare:** o speed.cloudflare.com informa um percentil alto das medições, e não a média, então tende a mostrar números acima dos do app na mesma rede.

### 4.2 Qual servidor usar (D27)

| Opção | Onde fica a outra ponta | Situação |
|---|---|---|
| **Cloudflare** | Data centers da Cloudflare, fora do provedor, com pontos no Brasil | **Escolhido.** Grátis, sem conta nem cadastro, funciona para qualquer cliente de qualquer provedor |
| Speedtest (Ookla) | Muitas vezes um servidor instalado pelo próprio provedor | O acesso à rede da Ookla exige SDK pago |
| M-Lab | Servidores de pesquisa | Publica os resultados com o IP do cliente em base pública |
| Servidor próprio em hospedagem grátis | — | Inviável: um teste consome centenas de MB, e os planos grátis limitam banda e proíbem esse uso |

**Como funciona com a Cloudflare:** o app baixa dados de `speed.cloudflare.com/__down` e envia para `speed.cloudflare.com/__up`, os mesmos endereços que o site da Cloudflare usa. O motor oficial deles é open-source.

**Risco:** não é uma API oficial com garantia de funcionamento; a Cloudflare pode mudar os endereços. Por isso o código do teste de velocidade fica isolado num único módulo do app, fácil de ajustar.

**Limite de uso:** a Cloudflare limita quanto cada endereço IP pode baixar. Em 01/12/2026, depois de vários testes seguidos da mesma casa, o download passou a receber `429 Too Many Requests` com espera de cerca de 50 minutos, enquanto o upload seguia aceito. O limite não é publicado. O app grava esse caso com o código `limite_do_servidor`, o teste rápido avisa o cliente sem culpar a internet e o painel mostra o teste como não disponível, e não como problema. Num provedor com CGNAT, muitos clientes saem pelo mesmo IPv4 e dividiriam esse limite; numa adoção real, o caminho é um servidor de teste na rede do próprio provedor, trocando só o endereço no módulo do teste.

### 4.3 Testes do diagnóstico (D25, D26)

| Teste | Pergunta que responde | Como coletar | Permissão |
|---|---|---|---|
| Modelo e versão do Android | "O aparelho é antigo ou limitado?" | `device_info_plus` | Nenhuma |
| Tipo de conexão | "Está mesmo no Wi-Fi ou caiu para o 4G?" | `connectivity_plus` | Nenhuma |
| Nome e identificador do Wi-Fi | "Está na rede certa? No roteador ou num repetidor?" | `network_info_plus` | Localização (D29) |
| IP local e gateway | "Está ligado ao roteador do provedor?" | `network_info_plus` | Nenhuma |
| Latência e perda até o roteador | "O problema é **dentro** de casa?" | TCP/HTTP + ping ICMP (`dart_ping`) | Nenhuma |
| Latência, perda e jitter até a internet | "O problema é **fora** de casa? A conexão oscila?" | Ping ICMP para **8.8.8.8** (Google) e **1.1.1.1** (Cloudflare) + latência TCP até o servidor do teste de velocidade, dentro do resultado da velocidade (D40) | Nenhuma |
| Caminho até a internet (traceroute) | "Em que ponto do caminho a conexão piora ou para?" | Pings de alcance limitado (`dart_ping`) até 8.8.8.8 (D48) | Nenhuma |
| Tempo de DNS | "Por que os sites demoram para começar a abrir?" | Cronometrar resoluções de nomes | Nenhuma |
| IP público | "Está saindo pela rede do provedor, e não por VPN ou 4G?" | Endpoint de *trace* da Cloudflare | Nenhuma |
| Teste de velocidade | "Quanto chega no aparelho?" | Cloudflare (4.2) | Nenhuma |
| Sinal Wi-Fi (dBm) | "Está longe do roteador?" | Código nativo (Kotlin) | Em geral nenhuma; validar em aparelhos |
| Faixa (2,4/5 GHz), canal e velocidade de link | "Está na faixa lenta?" | Código nativo (Kotlin) | Em geral nenhuma; validar |
| Suporte a 5 GHz | "Poderia usar a faixa rápida?" | Código nativo (Kotlin) | Nenhuma |
| Redes vizinhas por canal | "O canal está congestionado?" | `wifi_scan` | Localização precisa, a mesma do nome do Wi-Fi (um pedido só) |

**Observações:**
- O diagnóstico completo leva cerca de 1 minuto. O app precisa ficar em primeiro plano.
- O Android limita o scan de redes vizinhas a **4 scans a cada 2 minutos** com o app aberto. Um scan por diagnóstico basta.
- **Redes vizinhas:** guardar só canal, faixa e intensidade, nunca o nome nem o identificador das redes dos vizinhos (LGPD).

**Com quem o celular conversa em cada teste:**

| Teste | Outra ponta |
|---|---|
| Aparelho, tipo de conexão, Wi-Fi atual, IP local e gateway | Ninguém: o celular lê do próprio Android |
| Sinal, faixa, canal, velocidade de link, suporte a 5 GHz | Ninguém: código Kotlin lê do Android |
| Redes vizinhas | Ninguém: o celular escuta as redes ao redor |
| Latência e perda até o roteador | Roteador do cliente (gateway) |
| Latência, perda e jitter até a internet | 8.8.8.8 (Google) e 1.1.1.1 (Cloudflare) |
| Traceroute | Cada roteador do caminho até 8.8.8.8 |
| Tempo de DNS | DNS configurado no celular, normalmente o do provedor |
| IP público | Cloudflare |
| Teste de velocidade (último, por ser o mais pesado) | Cloudflare (speed.cloudflare.com) |

**Por que dois alvos de latência (D40):** se um bloquear o ping ou estiver instável, o outro confirma; se os dois estiverem ruins, o problema está na conexão do cliente, não no servidor. O 8.8.8.8 não serve para o teste de velocidade: ele responde ping e DNS, mas não envia nem recebe arquivos grandes. O teste de velocidade do próprio Google, na Pesquisa, é feito pelo M-Lab.

### 4.4 Para que serve o nome do Wi-Fi (D29)

1. **Rede errada:** cliente no Wi-Fi do vizinho, num roteador antigo ou na rede de visitantes.
2. **Faixa errada:** muitos provedores criam duas redes ("Casa" e "Casa_5G"); o nome mostra em qual o celular está.
3. **Preso no repetidor:** o identificador do ponto de acesso (BSSID) mostra se o celular está no roteador ou num repetidor distante.

O Android trata nome e identificador do Wi-Fi como dado de localização, por isso exige essa permissão. O app **não coleta GPS**. A permissão é pedida no diagnóstico, com uma frase explicando o motivo que só aparece enquanto o Android ainda vai perguntar (some depois que o cliente permite ou recusa de vez); se o cliente negar, o diagnóstico continua sem esses dados.

### 4.5 Preparação para iOS (D39)

O app não é compilado nem testado no iOS por enquanto, mas o código é organizado para que a adaptação futura seja pequena e localizada. Como o app é Flutter, telas, login, código de 6 dígitos, teste de velocidade e envio ao Supabase já funcionam nos dois sistemas. O cuidado está nas partes exclusivas do Android.

| Onde | Medida |
|---|---|
| **Mobile** | Manter a pasta `ios/` que o Flutter cria, mesmo sem uso |
| **Mobile** | Todo o código nativo de Wi-Fi fica atrás de **uma interface Dart única** (`WifiDetalhesService`). No Android ela chama o Kotlin; no iOS, futuramente, devolve "não disponível" |
| **Mobile** | Pacotes que só servem no Android (`wifi_scan`) ficam isolados atrás de interfaces; os demais são escolhidos com suporte aos dois sistemas |
| **Mobile** | As verificações de plataforma ficam num só lugar (`core/plataforma.dart`), sem `if (Android)` espalhado pelo código |
| **Contrato** | Todo teste aceita o status **`nao_suportado`**; campos exclusivos do Android (sinal, faixa, canal, vizinhas) são **opcionais** |
| **Web** | O painel mostra "não disponível neste aparelho" quando falta um dado, e as regras de interpretação ignoram o que não veio |
| **Backend** | Nada muda: o Supabase não depende do sistema do celular |

Essas medidas também ajudam no Android: aparelhos antigos ou fabricantes com restrições próprias podem não entregar algum dado, e o app e o painel já sabem lidar com isso.

**O que fica para quando o iOS entrar:** a implementação iOS da interface de Wi-Fi (que devolve "não disponível"), os textos de permissão do iPhone, compilar no macOS ou na nuvem e a conta do Apple Developer Program (anual). No iOS não é possível ler sinal Wi-Fi, faixa nem redes vizinhas, e o nome do Wi-Fi exige uma permissão especial da Apple. Não dá para garantir que compile de primeira sem testar; o que se garante é que a adaptação fica concentrada nesses pontos.

### 4.6 Pacotes Flutter

| Pacote | Uso |
|---|---|
| `supabase_flutter` | Login, RPCs, gravação de resultados |
| `connectivity_plus` | Tipo de conexão |
| `network_info_plus` | Nome/identificador do Wi-Fi, IP local, gateway |
| `device_info_plus` / `package_info_plus` | Modelo, versão do Android, versão do app |
| `permission_handler` | Pedir a localização, que libera o nome do Wi-Fi e as redes vizinhas |
| `wifi_scan` | Redes vizinhas (**só Android**, isolado atrás de interface) |
| `dart_ping` | Ping ICMP (a versão 10 já inclui o iOS) |
| `http` | IP público. O teste de velocidade usa o `HttpClient` do próprio Dart, que permite contar os bytes e cortar as conexões no fim do tempo |
| `shared_preferences` | Tema escolhido (D44) e últimos testes rápidos guardados no aparelho (D18) |
| `wakelock_plus` | Tela acesa enquanto o diagnóstico roda, para o Android não pausar o app no meio dos testes |
| Código nativo (Kotlin) | Sinal, faixa, canal, velocidade de link, suporte a 5 GHz |

> Antes de adotar, verifique no pub.dev a data da última versão, a compatibilidade com o Flutter atual e as issues abertas.

---

## 5. Backend e painel web

### 5.1 Backend: o que roda no Supabase

Não há servidor próprio. O backend é composto por:

| Peça | Itens |
|---|---|
| **Auth** | Login de clientes (CPF → e-mail interno) e operadores; papel no `app_metadata` |
| **Tabelas + RLS** | `operadores`, `clientes`, `sessoes_diagnostico`, `resultados_teste`, `configuracoes` (seção 7) |
| **Funções no banco (RPC)** | `gerar_codigo`, `cancelar_sessao`, `resgatar_codigo`, `iniciar_diagnostico`, `finalizar_diagnostico`, `meu_status` |
| **Funções internas** | `encerrar_sessoes` (desconecta o cliente) e `senha_confere` (compara a senha sem fazer login), liberadas só para o `service_role`, ou seja, só as Edge Functions chamam. `cliente_pode_diagnosticar` (cliente ativo e sem troca de senha pendente) e `expirar_sessoes` (job), que ninguém chama de fora. `pode_enviar_resultado` (a sessão é do cliente e está em execução), usada pela regra de gravação de `resultados_teste` |
| **Edge Functions** | `criar-cliente`, `resetar-senha`, `trocar-senha`, `bloquear-cliente`, `excluir-cliente` |
| **Jobs agendados (`pg_cron`)** | Expirar códigos e sessões paradas; apagar diagnósticos com mais de 90 dias |
| **Realtime** | `sessoes_diagnostico` (status ao vivo), `clientes` (lista e ficha atualizam sozinhas) e, na Etapa 3, `resultados_teste` |

### 5.2 Painel web: React + Vite + TypeScript (D4)

Gera um site estático (HTML, JS, CSS), sem servidor próprio. Os componentes de tela vêm do Mantine (D42). Os gráficos da Etapa 4 são barras simples em CSS (velocidade, latências, redes por canal) e, no dashboard do Início, linhas e colunas em SVG, sem biblioteca de gráficos, que pesaria uns 100 KB a mais no painel.

**Telas (D33):**

| Tela | Conteúdo |
|---|---|
| **Login** | E-mail e senha do operador. Qualquer recusa, inclusive de uma conta de cliente, mostra a mesma mensagem ("E-mail ou senha incorretos"), para não revelar quais contas existem |
| **Início** | O dashboard, com um botão Filtro para o período (todos, últimos 7, 30 ou 90 dias, ou dias escolhidos no calendário) e o cliente: diagnósticos por dia (por mês em períodos longos), resultado dos diagnósticos, velocidade, latência, pontos de atenção mais comuns, sinal do Wi-Fi, rede usada, aparelhos e situação dos clientes; escolhendo um cliente, o histórico e o último diagnóstico dele |
| **Diagnósticos** | Os em andamento, ao vivo, e o histórico no período escolhido, com status e a velocidade medida; o mesmo botão Filtro do Início escolhe o período (hoje, todos, últimos 7, 30 ou 90 dias, ou dias no calendário) e o cliente |
| **Clientes** | Lista com CPF mascarado (`***.456.789-**`) e nome; botão "Cadastrar cliente" |
| **Ficha do cliente** | Nome, CPF mascarado, situação (ativo, bloqueado, aguardando troca de senha); ações (resetar senha, bloquear, editar nome, excluir); botão **Gerar código**; histórico de diagnósticos |
| **Código ativo** | Código grande, visível até o cliente tocar em Iniciar; contagem regressiva do prazo atual (10 min para digitar, 5 min para iniciar) e status ao vivo (aguardando → conectado → em execução → concluído) |
| **Diagnóstico** | Cartões por teste chegando ao vivo, com indicador verde/amarelo/vermelho e interpretações; dados ausentes aparecem como "não disponível neste aparelho". Durante a execução, os testes que ainda não chegaram já aparecem como cartões carregando, na ordem do app: o da vez como "Testando" e os outros como "Na fila" |
| **Navegação** | Ficha do cliente e Diagnóstico têm uma seta de voltar no canto superior esquerdo: volta para a tela anterior do painel ou, se a página foi aberta por link, para a página de cima |

### 5.3 Interpretação automática (D32)

Regras simples no painel, aplicadas na hora de exibir. Cada regra só roda quando os dados de que ela depende vieram (por exemplo, "canal congestionado" exige o scan de redes vizinhas). Os limites abaixo são **propostas iniciais** a validar com técnicos de suporte:

| Situação detectada | Mensagem ao operador |
|---|---|
| Latência até o roteador acima de 50 ms | Latência alta na rede local: possível interferência no Wi-Fi ou roteador sobrecarregado |
| Sinal Wi-Fi abaixo de −70 dBm | Sinal fraco: aparelho longe do roteador ou com obstáculos |
| Celular em 2,4 GHz e aparelho compatível com 5 GHz | Aparelho na faixa mais lenta; pode ser migrado para 5 GHz |
| Canal atual com muitas redes vizinhas (ex.: 8 ou mais) | Canal congestionado; recomenda-se trocar o canal no roteador |
| Perda de pacotes acima de 2% | Conexão instável |
| Jitter acima de 30 ms | Oscilação: chamadas e jogos podem travar |
| DNS acima de 200 ms | Resolução de nomes lenta |
| Conectado em dados móveis | Diagnóstico de Wi-Fi não se aplica; peça para o cliente conectar no Wi-Fi |
| VPN ligada | Os testes passam pela VPN e podem não mostrar a rede do provedor |

**Níveis de cada teste:** verde (**Bom**, nenhuma regra acionada), amarelo (**Atenção**), vermelho (**Problema**: perda de pacotes ou teste que falhou por causa da rede, como sem resposta ou tempo esgotado) e cinza (**Não disponível**: aparelho sem suporte, permissão negada, teste pulado em dados móveis, teste de Wi-Fi com o celular fora do Wi-Fi, ou velocidade barrada pelo limite de uso do servidor do teste). Os limites ficam juntos em `apps/web/src/lib/interpretacao.ts` (`LIMITES`), para o ajuste com o suporte.

**Refinamentos das regras acima:**

- Em 2,4 GHz, o canal congestionado conta também as redes em canais sobrepostos (até 4 canais de distância), que interferem do mesmo jeito.
- Perda até o roteador com nenhuma perda até a internet (que passa pelo roteador) vira **Atenção**, e não Problema: o mais provável é o roteador responder ao ping com prioridade baixa. Com 10 pings, um só perdido já dá 10%.
- Uma latência que falhou não traz o alvo nos dados; o nome do cartão sai da posição, porque o app sempre mede roteador, Google e Cloudflare nessa ordem.

---

## 6. Hospedagem

### 6.1 O que fica onde

| Peça | Onde roda | Custo |
|---|---|---|
| Banco, login, Realtime, Edge Functions | **Supabase** (nuvem) | Grátis |
| Painel web | **Cloudflare** (D35) | Grátis |
| App | Celular do cliente | Grátis (APK direto) |
| Servidor do teste de velocidade e IP público | Cloudflare (speed.cloudflare.com) | Grátis, sem conta |
| Alvos de latência | 8.8.8.8 (Google) e 1.1.1.1 (Cloudflare) | Grátis, sem conta |

A Cloudflare aparece em **dois papéis sem relação entre si**: a outra ponta do teste de velocidade (o app acessa endereços públicos, sem conta) e a hospedagem do painel (exige a sua conta grátis, conectada ao GitHub).

### 6.2 Cloudflare (D35)

1. Criar a conta e **conectar o repositório do GitHub** (funciona com repositório privado).
2. Informar a pasta do painel (`apps/web`), o comando de build (`npm run build`) e a pasta gerada (`dist`).
3. Cadastrar duas variáveis: endereço do Supabase e chave pública dele.
4. A cada `push` na `main` que mexa em `apps/web`, a Cloudflare compila e publica sozinha em `projetoacsdiagnostico.pages.dev` (configuração em 11.3).

- **A publicação não usa GitHub Actions** nem gasta minutos do GitHub: o build roda nos servidores da Cloudflare. O GitHub Actions só roda a verificação dos PRs. No plano grátis do Pages são 500 builds por mês; conta um build por push que gera publicação, e as visitas ao painel não contam.
- **A página é pública, os dados não:** quem abrir o link vê só a tela de login. Os dados só aparecem para operadores logados, e o Supabase (RLS) bloqueia qualquer acesso sem login.
- **Pages, não Workers:** a Cloudflare recomenda Workers com arquivos estáticos para projetos novos, mas o Worker exige um arquivo de configuração no repositório. O Pages não exige nada e já serve as rotas do painel (`/clientes/<id>`) sem ajuste.
- Arquivos estáticos são grátis e ilimitados nos dois.

### 6.3 Supabase (plano grátis)

| Item | Limite (out/2026) |
|---|---|
| Projetos ativos | 2 |
| Banco | 500 MB |
| Realtime | 200 conexões simultâneas; 2 milhões de mensagens/mês |
| Edge Functions | 500 mil execuções/mês |
| **Pausa** | **O projeto pausa após 7 dias sem uso.** Os dados são mantidos; para reativar, abra o projeto e clique em **Resume project** (possível até 1 ano após a pausa) |

**Uso dos 2 projetos grátis:** **desenvolvimento** (`acs-diagnostico-dev`, já criado) e **demonstração** (criar perto da apresentação), para não misturar dados de teste com os de quem estiver avaliando. Região **South America (São Paulo)**.

### 6.4 Por que não as outras opções

| Plataforma | Motivo |
|---|---|
| GitHub Pages | Com repositório privado no plano grátis, não está disponível; além disso, proíbe uso comercial |
| Vercel (Hobby) | Proíbe uso comercial |
| Netlify | Plano grátis por créditos (300/mês), que acabam rápido com deploys frequentes |
| Render | O servidor grátis "dorme" após 15 min sem uso; não precisamos de servidor |

---

## 7. Banco de dados

### 7.1 Tabelas

```mermaid
erDiagram
  OPERADORES ||--o{ CLIENTES : cadastra
  CLIENTES ||--o{ SESSOES_DIAGNOSTICO : tem
  OPERADORES ||--o{ SESSOES_DIAGNOSTICO : gera
  SESSOES_DIAGNOSTICO ||--o{ RESULTADOS_TESTE : contem

  OPERADORES {
    uuid id PK
    text nome
    timestamptz criado_em
  }
  CLIENTES {
    uuid id PK
    char cpf
    text nome
    boolean ativo
    boolean deve_trocar_senha
    timestamptz senha_temp_expira_em
    timestamptz termo_aceito_em
    uuid criado_por FK
    timestamptz criado_em
  }
  SESSOES_DIAGNOSTICO {
    uuid id PK
    uuid cliente_id FK
    uuid operador_id FK
    char codigo
    text status
    int tentativas_erradas
    jsonb aparelho
    timestamptz criado_em
    timestamptz expira_em
    timestamptz conectado_em
    timestamptz iniciado_em
    timestamptz finalizado_em
  }
  RESULTADOS_TESTE {
    uuid id PK
    uuid sessao_id FK
    text tipo
    text status
    text schema_versao
    jsonb dados
    jsonb erro
    timestamptz iniciado_em
    timestamptz concluido_em
    timestamptz recebido_em
  }
  CONFIGURACOES {
    text nome_provedor
    text telefone_suporte
  }
```

| Tabela | Campos principais | Observações |
|---|---|---|
| `operadores` | id (= id do Auth), nome | Criados manualmente no Supabase |
| `clientes` | id (= id do Auth), CPF (11 dígitos, único), nome, ativo, marca de troca de senha, validade da senha temporária, data do aceite do termo | CPF validado pelos dígitos verificadores |
| `sessoes_diagnostico` | cliente, operador, código, status, tentativas erradas, resumo do aparelho, datas do ciclo de vida | Uma sessão ativa por cliente |
| `resultados_teste` | sessão, `tipo` (aparelho, conexao, wifi_atual, wifi_vizinhas, latencia, traceroute, dns, ip_publico, velocidade), status (ok/erro/parcial/nao_suportado), versão do formato, `dados` e `erro` (JSON do contrato), início e fim do teste, `recebido_em` (hora do servidor) | Uma linha por teste; a latência pode ter mais de uma (roteador e internet). O `id` é gerado pelo app, para que o reenvio de um resultado não grave duas linhas |
| `configuracoes` | nome do provedor, telefone de suporte | Uma linha só; editada no Supabase |

Os **testes rápidos** não são gravados no banco (D18): ficam só no aparelho, os 10 últimos, e são apagados quando o cliente sai do app. As **interpretações** não são gravadas: o painel calcula na hora (D32).

**Índices úteis:** `clientes(cpf)` único; `sessoes_diagnostico(cliente_id, criado_em)` para o histórico; `sessoes_diagnostico(criado_em)` para a página Diagnósticos, que busca por período; `resultados_teste(sessao_id, recebido_em)`.

### 7.2 Regras de acesso (RLS)

RLS ligado em todas as tabelas; o que não estiver liberado fica negado.

| Tabela | Operador | Cliente (app) |
|---|---|---|
| `operadores` | Lê | Nada |
| `clientes` | Lê todos e edita só o nome (GRANT só na coluna `nome`). Criar, resetar, bloquear e excluir só via Edge Functions | Lê só o próprio registro (via `meu_status`) |
| `sessoes_diagnostico` | Lê todas; gera e cancela via RPC | **Nada direto**: só via RPCs (`resgatar_codigo`, `iniciar_diagnostico`, `finalizar_diagnostico`) |
| `resultados_teste` | Lê todos | **Só grava**, e só na própria sessão em execução, se estiver ativo e sem troca de senha pendente. Não escolhe a hora de recebimento, e `dados` tem tamanho máximo |
| `configuracoes` | Lê | Lê, inclusive sem login (a tela "Esqueci a senha" mostra o telefone do suporte antes do login) |

**Acesso às tabelas (GRANT):** o projeto foi criado com "Automatically expose new tables" **desligado**. Por isso cada migração precisa liberar explicitamente o acesso das tabelas que o app e o painel usam (`grant ... to authenticated`). São duas camadas: o GRANT diz quem pode chegar à tabela; o RLS diz quais linhas cada usuário vê ou grava. O "Enable automatic RLS" está **ligado**, então toda tabela nova já nasce com RLS.

**Por que RPCs para o app:** a validação "código certo, do próprio cliente, dentro do prazo, ainda não usado" precisa acontecer numa operação só, e o app não deve conseguir ler a tabela de sessões.

### 7.3 Jobs agendados (`pg_cron`)

- A cada minuto (`expirar_sessoes`): código sem uso há 10 min e sessão conectada sem iniciar há 5 min viram `expirado`; sessão em execução sem dados há 3 min vira `interrompido`. Os 3 min contam a partir do último resultado recebido (`recebido_em`), ou do Iniciar se ainda não chegou nenhum.
- Uma vez por dia: apagar sessões e resultados com mais de **90 dias** (D37).

---

## 8. Repositório e contrato de dados

### 8.1 Monorepo (D3, D41)

**Repositório:** [`brunof01/ProjetoAcsDiagnostico`](https://github.com/brunof01/ProjetoAcsDiagnostico). Ele foi criado como um projeto Flutter com tudo na raiz; na Etapa 0 vira o monorepo:

| Hoje (raiz) | Depois |
|---|---|
| `android/`, `ios/`, `lib/`, `test/`, `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`, `.metadata` | Movidos com `git mv` para `apps/mobile/` (preserva o histórico) |
| `web/` (plataforma web do Flutter) | Removida: o app é Android, com iOS preparado; evita confusão com o painel web |
| `build/`, `.dart_tool/`, `.idea/` | Gerados localmente; não vão para o git. Recriados ao abrir `apps/mobile` no Android Studio e rodar `flutter pub get` |
| `graphify-out/` | Saída de ferramenta: fora do git (`.gitignore`), salvo decisão contrária |
| `.gitignore` | Um na raiz (chaves, saídas de ferramentas, arquivos do sistema) e o do Flutter em `apps/mobile/` |
| `README.md`, `docs/` | Ficam na raiz |

**Nome:** renomeado para `ProjetoAcsDiagnostico` em novembro/2026, já que o repositório passou a ter o app, o painel e o banco. O GitHub redireciona o endereço antigo, e cada colega atualiza o remoto com `git remote set-url origin https://github.com/brunof01/ProjetoAcsDiagnostico.git`.


```text
ACS/
├── README.md                # guia de desenvolvimento da equipe
├── CLAUDE.md                # regras do projeto para o Claude Code
├── .gitignore               # inclui .env.local e env.json
├── .github/workflows/       # verificação automática dos PRs
├── apps/
│   ├── mobile/              # Flutter (Android)
│   │   └── env.example.json # nomes das variáveis, sem valores
│   └── web/                 # React + Vite + TypeScript
│       └── .env.example     # nomes das variáveis, sem valores
├── supabase/
│   ├── migrations/          # SQL versionado (tabelas, RLS, RPCs, jobs)
│   ├── functions/           # Edge Functions
│   └── seed.sql             # dados de teste
├── contracts/
│   ├── schemas/             # formato do JSON de cada tipo de teste
│   └── examples/            # exemplos válidos e inválidos
└── docs/
    └── PLANEJAMENTO.md
```

No dia a dia: o **Android Studio** abre só a pasta `apps/mobile`; o **VS Code** abre o restante (painel web e Supabase).

**App Flutter:**

```text
apps/mobile/lib/
├── main.dart                # abre o app com o tema e o Supabase
├── tema.dart                # cores e estilos dos temas claro e escuro
├── core/                    # todas as chamadas ao Supabase, dados do aparelho, rede Wi-Fi, permissão de localização, tela acesa, tema escolhido, últimos testes rápidos, plataforma
├── contrato/                # modelo do resultado de teste, seguindo contracts/
├── testes/                  # um arquivo por teste (aparelho, conexão, Wi-Fi, vizinhas, latência, traceroute, DNS, IP, velocidade) e o orquestrador (ordem, envio, fim)
├── telas/                   # login, primeiro acesso, início, código, início e execução do diagnóstico, teste rápido, termo de uso
├── componentes/             # peças reaproveitadas nas telas (estrutura das telas, aviso, aviso de dados móveis, botão, campo do código, logo, texto do termo)
└── platform/                # interface única para recursos nativos (WifiDetalhesService)
apps/mobile/android/...      # Kotlin: sinal, faixa, canal, link, 5 GHz; ícone e abertura do app com a marca do painel
apps/mobile/ios/...          # gerado pelo Flutter; mantido sem uso por enquanto
```

**Painel web:**

```text
apps/web/src/
├── lib/                     # todas as chamadas ao Supabase (conta, clientes, sessões, diagnósticos e tipos dos resultados), Realtime, CPF, formatação e as regras da seção 5.3
├── paginas/                 # login, início, diagnósticos, diagnóstico, clientes, ficha do cliente
├── componentes/             # moldura, quadro do código, cartão de resultado, histórico, barras, ícones e demais peças das telas
├── App.tsx                  # rotas
└── tema.ts, tema.css        # visual do painel
```

### 8.2 Contrato de dados

O "contrato" é o formato do JSON que o app envia em cada teste. Para app e painel nunca discordarem:

1. **Fonte única:** um JSON Schema por tipo de teste em `contracts/schemas/`.
2. **Versão explícita:** todo resultado leva `schema_versao`. Mudança que quebra → nova versão.
3. **Modelos:** no painel, gerar os tipos TypeScript a partir dos schemas. No app, o modelo Dart é escrito à mão e conferido por testes automáticos que comparam o JSON gerado com `contracts/examples/` (D46).
4. **Validação:** no app, pelos testes automáticos (D46) e, na gravação, pelo banco, que recusa tipo, status e tamanho fora do contrato; no painel ao exibir, tolerando campos desconhecidos.
5. **Dados que podem faltar** (D39): todo teste aceita o status `nao_suportado`, e os campos exclusivos do Android são opcionais.

Exemplo do formato (ilustrativo):

```json
{
  "schema_versao": "1.0",
  "tipo": "latencia",
  "status": "ok",
  "iniciado_em": "2026-10-30T19:30:02Z",
  "concluido_em": "2026-10-30T19:30:12Z",
  "dados": {
    "alvo": "gateway",
    "host": "192.168.0.1",
    "metodo": "icmp",
    "enviados": 20,
    "recebidos": 19,
    "perda_pct": 5.0,
    "rtt_ms": { "min": 2.1, "media": 4.8, "max": 31.0, "jitter": 3.2 }
  }
}
```

---

## 9. Desenvolvimento e distribuição do app (D36)

| Momento | Como o app chega ao celular |
|---|---|
| **Desenvolvendo** | Celular no cabo USB + **Run** no Android Studio: ele compila e instala no seu celular |
| **Testadores** (professor, colegas, alguém da IXC) | Gerar o arquivo `app-release.apk` (`flutter build apk --release`) e enviar por WhatsApp, Drive ou link. A pessoa baixa, permite "instalar apps desta fonte" e instala |

**O app não depende do PC:** ele conversa direto com o Supabase pela internet do celular. O PC só é necessário para programar. O painel web, durante o desenvolvimento, roda no PC (`npm run dev`) e fala com o mesmo Supabase; publicado, roda na Cloudflare.

---

## 10. LGPD e riscos

### 10.1 Dados coletados

| Dado | É dado pessoal? | Cuidado |
|---|---|---|
| CPF e nome | Sim | Mascarado nas listas; acesso só para operadores |
| IP público | Sim | Apagado junto com o diagnóstico (90 dias) |
| Nome e identificador do Wi-Fi do cliente | Sim (pode indicar o endereço) | Mostrado só ao operador |
| **Redes vizinhas** | Sim, **de terceiros** | Guardar só canal, faixa e intensidade |
| Modelo do aparelho, versão do Android | Baixo risco | — |
| Localização GPS | Sim | **Não coletar** |

**O que informar ao cliente:**
- **Termo no primeiro acesso:** quais dados são coletados, para quê (atendimento de suporte), quem vê (o suporte do provedor), por quanto tempo (90 dias) e como pedir a exclusão (contatar o provedor).
- **Tela de início de cada diagnóstico:** resumo do que vai ser coletado nesse atendimento.
- **Permissão de localização:** uma frase explicando que serve para identificar a rede Wi-Fi.

**Exclusão:** pelo botão "Excluir cliente" no painel (D38). **Retenção:** limpeza automática após 90 dias (D37).

Como é um projeto de ideia, sem uso por clientes reais por enquanto, os papéis formais da LGPD (controlador e operador) ficam para uma eventual adoção pela IXC.

### 10.2 Riscos técnicos

| Risco | Impacto | Mitigação |
|---|---|---|
| Endereços de teste da Cloudflare mudarem | Teste de velocidade para de funcionar | Código do teste isolado num módulo |
| Limite de uso da Cloudflare por IP (com CGNAT, dividido entre clientes) | Download ou upload sem medida por cerca de 1 hora | Erro próprio (`limite_do_servidor`), sem acusar problema na internet do cliente; numa adoção real, servidor de teste na rede do provedor |
| Fabricantes de Android com restrições próprias (ex.: Xiaomi) | Permissões ou leituras de Wi-Fi falham | Testar em 3 a 5 marcas diferentes |
| Pacotes Flutter desatualizados | Retrabalho | Cada teste isolado; código nativo próprio se preciso |
| Supabase pausa após 7 dias sem uso | Demonstração fora do ar | Usar com frequência; reativar antes de apresentar |
| Teste mede o celular, não o link | Conclusões erradas | Interpretação deixa claro "medido no aparelho X, Wi-Fi 2,4 GHz" |
| Consumo de dados móveis | Reclamação do cliente | Aviso e confirmação (D28) |
| Cliente sai do app no meio | Diagnóstico incompleto | Status `interrompido`; resultados parciais aproveitados |
| Senha temporária ditada errado | Atrito no primeiro acesso | Sem caracteres ambíguos (D8); reset rápido no painel |
| Limites das regras de interpretação | Operador mal orientado | Validar com técnicos de suporte |
| Debug distorce o teste de velocidade | Números errados nos testes | Testar sempre com a versão release |
| Limite de login por IP com CGNAT | Com uso real, vários clientes do provedor saem pelo mesmo IP público e podem ser bloqueados juntos | 30 tentativas/5 min serve para o MVP; aumentar o limite se o sistema for usado por clientes reais |
| Código preparado para iOS nunca foi compilado no iOS | Ajustes ao adaptar | Partes exclusivas do Android isoladas (D39); adaptação localizada |

---

## 11. Configuração dos serviços

Registro do que já foi configurado e de como cada parte encontra as chaves.

### 11.1 Supabase — projeto de desenvolvimento (configurado em 01/11/2026)

| Item | Valor |
|---|---|
| Conta | Criada com login pelo GitHub; organização no plano Free |
| Projeto | `acs-diagnostico-dev`, região South America (São Paulo) |
| Enable Data API | Ligado |
| Automatically expose new tables | **Desligado** (as migrações fazem GRANT explícito) |
| Enable automatic RLS | **Ligado** |
| Allow new users to sign up | Desligado |
| Confirm email | Desligado |
| Allow anonymous sign-ins | Desligado |
| Email provider | Ligado |
| Require current password when updating | Ligado |
| Minimum password length | 8 |
| Password requirements | Nenhuma |
| E-mail interno dos clientes | `CPF@clientes.acsdiag.local` (testado e aceito) |
| E-mail dos operadores | Fictício, `nome@operadores.acsdiag.local`. Sem recuperação por e-mail: se esquecer a senha, apagar e recriar o usuário |

### 11.2 Chaves e variáveis de ambiente

| Parte | Onde ficam a URL e a publishable key | Vai para o GitHub? |
|---|---|---|
| Painel web (Vite) | `apps/web/.env.local` com `VITE_SUPABASE_URL` e `VITE_SUPABASE_PUBLISHABLE_KEY` | Não (`.gitignore`); o repositório tem `.env.example` |
| Painel publicado | Variáveis de ambiente do projeto na Cloudflare, com os mesmos nomes | — |
| App Flutter | `apps/mobile/env.json`, lido com `--dart-define-from-file=env.json` (configurado no botão Run do Android Studio) | Não (`.gitignore`); o repositório tem `env.example.json` |
| Edge Functions | Nenhum arquivo: o Supabase entrega URL e chaves automaticamente | — |

- A **publishable key** é pública por natureza (vai no APK e no JavaScript do painel). O arquivo de ambiente serve para trocar entre os projetos de desenvolvimento e demonstração sem mudar o código.
- A **secret key** nunca vai em arquivo, repositório ou chat. Se vazar, gerar outra em Project Settings → API Keys.

### 11.3 Cloudflare — painel publicado (configurado em 21/11/2026)

| Item | Valor |
|---|---|
| Tipo de projeto | **Pages** (Workers & Pages → Create application → Pages → Import an existing Git repository) |
| Repositório | `brunof01/ProjetoAcsDiagnostico`, com o app da Cloudflare instalado no GitHub só para esse repositório |
| Endereço | `https://projetoacsdiagnostico.pages.dev` |
| Root directory | `apps/web` |
| Build | Preset React (Vite), comando `npm run build`, saída `dist` |
| Variáveis | `VITE_SUPABASE_URL` e `VITE_SUPABASE_PUBLISHABLE_KEY` (as mesmas do `.env.local`) |
| Production branch | `main`, com publicação automática |
| Preview branches | **None**: push nas outras branches não gera build |
| Build watch paths | Include `apps/web/*`: merge que não mexe no painel não gera build |

- Os builds e o histórico de publicações ficam em **Deployments**. Cada publicação tem um endereço próprio, guardado por 30 dias, e dá para voltar a uma versão anterior com **Rollback to this deployment**.
- Trocar uma variável não gera build: depois de salvar, é preciso refazer o último deploy em **Deployments**.
- Para ter um endereço de teste da `dev`, trocar as preview branches para **Custom branches** com `dev`.

---

## 12. Trabalho em equipe

O projeto tem mais de um desenvolvedor. O guia completo para a equipe está no `README.md` do repositório; aqui ficam as regras que fazem parte do plano.

### 12.1 Branches e Pull Requests

| Branch | Papel | Quem escreve nela |
|---|---|---|
| `main` | Produção (o que está publicado) | Ninguém diretamente; só recebe PR da `dev` |
| `dev` | Integração do trabalho da equipe | Ninguém diretamente; só recebe PR das branches de tarefa |
| `ACS-XX` | Uma tarefa (ID do cartão), criada a partir da `dev` atualizada | Quem está fazendo a tarefa |

- Todo PR de tarefa tem **base `dev`** e passa por revisão antes do merge.
- Todo PR para a `dev` roda a verificação automática (`.github/workflows/verificacao.yml`). O merge só acontece com ✓ nas três verificações: App, Painel e Contrato.
- A `dev` vai para a `main` por PR quando estiver estável, por exemplo no fim de cada etapa do roadmap.
- O painel publicado na Cloudflare é atualizado a partir da `main`.

### 12.2 Padrão de commits

Formato: `ACS-XX [ÁREA] descrição do que foi feito`, com até 3 commits por tarefa, um para cada área que ela mexeu.

| Tag | O que entra |
|---|---|
| `[BACK]` | `supabase/functions/` e `supabase/config.toml` |
| `[FRONT]` | `apps/web` e `apps/mobile` |
| `[DB]` | `supabase/migrations/`, `supabase/seed.sql` e `contracts/` |

A documentação vai no commit da área que ela descreve; doc que não é de nenhuma área (regras de equipe, visão geral) vai no commit da área principal da tarefa.

### 12.3 Banco compartilhado

- Toda a equipe usa o mesmo projeto Supabase de desenvolvimento.
- **Mudança no banco só por migração** em `supabase/migrations/`, entregue por PR. Ninguém cria ou altera tabelas, RLS ou funções direto no painel do Supabase.
- **Testar antes do PR:** o responsável pelo projeto, que tem a senha do banco, aplica a migração e publica as Edge Functions no Supabase de desenvolvimento; a mudança é testada no app e no painel, e só então o PR sobe.
- Migração aplicada não é editada, nem antes do merge; uma correção vira uma migração nova.
- PR que muda o contrato (`contracts/`) diz o que mudou e se app e painel já foram ajustados.

### 12.4 Acessos e chaves

| Serviço | Acesso dos colegas |
|---|---|
| GitHub | Colaboradores do repositório |
| Supabase | Membros da organização (conferir o que o plano grátis permite) |
| Cloudflare | Membros da conta, só para quem mexer na publicação |

- A **URL e a publishable key** podem ser passadas aos colegas; cada um cria o próprio `.env.local` e `env.json`.
- A **senha do banco e a secret key** ficam só com o responsável pelo projeto.
- **Proteção de branches:** no GitHub Free, regras que bloqueiam push direto na `main` e na `dev` só existem em repositórios **públicos**. Em repositório **privado**, é preciso o GitHub Pro, que estudantes podem obter gratuitamente pelo GitHub Student Developer Pack, para repositórios da conta pessoal. Sem proteção, as regras valem por combinação da equipe e pelo `CLAUDE.md`.

### 12.5 Claude Code

- Cada pessoa roda a própria sessão **na raiz do repositório**, sempre numa branch `ACS-XX`.
- O `CLAUDE.md` traz as regras fixas: fluxo de git, padrão de commits, nunca usar a secret key, RLS e GRANT explícito em toda tabela nova, seguir o contrato, código específico do Android isolado e `docs/PLANEJAMENTO.md` como fonte da verdade.

### 12.6 Fonte da verdade

O `docs/PLANEJAMENTO.md` no repositório é a versão oficial. O artifact e o documento do projeto no Claude são cópias de leitura, atualizadas a partir dele.

---

## Roadmap por etapas

### Etapa 0 — Fundamentos (≈ 1–2 semanas)

**Backend (Supabase)**

- [x] Criar o projeto de desenvolvimento `acs-diagnostico-dev` (São Paulo)
- [ ] Criar o projeto de demonstração (perto da apresentação)
- [x] Configurar Auth: confirmação de e-mail, cadastro público e login anônimo desligados; senha mínima 8; exigir senha atual na troca
- [ ] Conferir o limite de login por IP (Rate Limits)
- [x] Testar se o domínio do e-mail interno é aceito (aceito em 01/11/2026)
- [x] Criar a pasta `supabase/` com a primeira migração (tabelas + RLS + GRANTs explícitos + papel `operador` no `app_metadata`)
- [x] Criar o operador de teste (e-mail fictício `@operadores.acsdiag.local`)

**Web**

- [x] Criar o projeto React + Vite + TypeScript em `apps/web`
- [x] Conectar a Cloudflare ao repositório e publicar o painel (seção 11.3)

**Mobile**

- [x] Projeto Flutter já existente, movido para `apps/mobile` (compilado só para Android; pasta `ios/` mantida)
- [x] Reabrir no Android Studio pela pasta `apps/mobile` e rodar `flutter pub get`
- [x] Criar `core/plataforma.dart` e a interface `WifiDetalhesService`, ainda vazias
- [ ] Rodar no celular pelo cabo e gerar um primeiro APK release

**Comum**

- [x] Criar o repositório no GitHub (`ProjetoAcsDiagnosticoMobile`)
- [x] **Primeira tarefa:** converter em monorepo (seção 8.1): mover o Flutter para `apps/mobile` com `git mv`, remover a plataforma `web/` do Flutter, separar os `.gitignore`
- [x] Renomear o repositório para `ProjetoAcsDiagnostico` e atualizar a URL no README
- [x] Estrutura do monorepo, `.gitignore`, `.env.example` e `env.example.json`
- [x] Criar a branch `dev` a partir da `main`
- [x] Subir por PR o `README.md` novo (rascunho pronto em 01/11/2026), o `docs/PLANEJAMENTO.md` e o `CLAUDE.md`
- [ ] Convidar os colegas: GitHub (colaboradores), Supabase (membros da organização) e, depois, Cloudflare
- [ ] Proteger `main` e `dev` contra push direto, se o plano do GitHub permitir (seção 12.4)
- [ ] Opcional: definir `dev` como branch padrão no GitHub
- [x] Definir o contrato v1 (schemas e exemplos dos tipos de teste), com o status `nao_suportado` e os campos de Wi-Fi opcionais

### Etapa 1 — Autenticação e cadastro de clientes (≈ 2 semanas)

**Backend**

- [x] Tabelas `operadores`, `clientes`, `configuracoes` com RLS
- [x] Edge Functions `criar-cliente`, `resetar-senha`, `trocar-senha`, `bloquear-cliente`, `excluir-cliente`
- [x] Validação de CPF e geração da senha temporária (8 caracteres sem ambíguos, 72 h)
- [x] RPC `meu_status` (troca pendente, termo pendente, senha expirada, bloqueado)

**Web**

- [x] Login do operador
- [x] Lista e busca de clientes (CPF mascarado)
- [x] Cadastro (CPF + nome) com a senha temporária exibida uma vez e botão copiar
- [x] Ficha do cliente com resetar senha, bloquear/desbloquear, editar nome e excluir (com confirmação na tela)

**Mobile**

- [x] Tela de login (CPF com máscara + senha)
- [x] Primeiro acesso: termo de uso + criação da nova senha; o termo fica disponível para leitura na tela inicial
- [x] "Esqueci a senha" com o telefone do provedor
- [x] Manter logado; botão Sair

### Etapa 2 — Código e sessão de diagnóstico (≈ 1–2 semanas)

**Backend**

- [x] Tabela `sessoes_diagnostico` com RLS
- [x] RPCs `gerar_codigo`, `resgatar_codigo`, `iniciar_diagnostico`, `finalizar_diagnostico`
- [x] Regras: 10 min, uso único, 5 tentativas, novo código cancela o anterior
- [x] Jobs `pg_cron` para expirar e interromper sessões
- [x] Ligar o Realtime para as mudanças de status

**Web**

- [x] Botão "Gerar código" na ficha do cliente
- [x] Código grande com contagem regressiva e status ao vivo
- [x] Botão copiar ao lado do código, para o operador passar ao cliente
- [x] Lista e ficha de clientes atualizando sozinhas (Realtime; se ele cair, atualização a cada 3 s)

**Mobile**

- [x] Tela "Diagnóstico com código"
- [x] Tela de início do diagnóstico com o botão Iniciar
- [x] Mensagens de erro genéricas

### Etapa 3 — Testes e coleta de dados (≈ 4–5 semanas)

**Backend**

- [x] Tabela `resultados_teste` com RLS (gravação só na própria sessão em execução)
- [x] Ligar `resultados_teste` no Realtime

**Mobile**

- [x] **Teste rápido** (latência, download, upload via Cloudflare) com velocímetro ao vivo, resultado na tela e os 10 últimos resultados guardados no aparelho
- [x] Aviso e confirmação em rede móvel, no diagnóstico e no teste rápido
- [x] Tela de andamento do diagnóstico, com os testes na ordem mandada pelo banco e a tela acesa até o fim
- [x] Envio de cada resultado assim que termina, com nova tentativa se a rede falhar
- [x] Testes: aparelho, tipo de conexão, Wi-Fi atual (endereços, nome, identificador, sinal, faixa, canal, link e 5 GHz), redes vizinhas, latência, perda e jitter por ping (roteador, 8.8.8.8 e 1.1.1.1), traceroute até 8.8.8.8, DNS, IP público e velocidade (com latência e jitter até a Cloudflare)
- [x] Código nativo em Kotlin atrás da interface `WifiDetalhesService`: sinal, faixa, canal, velocidade de link, suporte a 5 GHz
- [x] Redes vizinhas por canal (sem guardar nomes dos vizinhos)
- [x] Pedido da permissão de localização com explicação; seguir sem os dados se negada
- [ ] Testes em 3 a 5 aparelhos de marcas diferentes, sempre com APK release

### Etapa 4 — Recebimento e dashboard (≈ 2–3 semanas)

**Web**

- [x] Tela do diagnóstico: cartões por teste chegando ao vivo (busca inicial + Realtime), com resumo e pontos de atenção
- [x] Indicadores verde/amarelo/vermelho e regras de interpretação (seção 5.3), que ignoram dados ausentes
- [x] "Não disponível neste aparelho" para dados que não vieram
- [x] Histórico de diagnósticos na ficha do cliente, com a velocidade de cada um
- [x] Página Diagnósticos (em andamento e histórico por período) e tela inicial com a busca de cliente, onde vão entrar os dashboards
- [x] Gráficos simples: barras de velocidade, latências e redes por canal
- [x] Dashboard no Início, com todos os clientes ou um só, e o último diagnóstico de cada cliente na lista de clientes

**Backend**

- [x] Ajustes de índices e consultas do histórico (índice novo em `sessoes_diagnostico(criado_em)` para a tela inicial)

### Etapa 5 — Publicação, LGPD e testes com usuários (≈ 1–2 semanas)

**Backend**

- [ ] Job de limpeza dos diagnósticos com mais de 90 dias
- [ ] Revisão das regras de acesso (tentar acessar dados sem login e com outro cliente)
- [ ] Possibilidade, não obrigatória: o banco entregar o CPF já mascarado ao painel. Hoje a máscara é só na tela, e o CPF completo chega ao navegador do operador (visível no F12); a busca por CPF continuaria sendo feita no banco

**Web**

- [ ] Revisão final da publicação na Cloudflare
- [ ] Página com o termo de uso e a política de privacidade

**Mobile**

- [ ] Texto final do termo e das explicações de permissão
- [x] Ajustes visuais antes dos testes com usuários: topo compacto que recolhe com o teclado, abertura animada a partir do ícone, primeiro acesso em dois passos (termo e senha), código que conecta sozinho e velocímetro ao vivo no teste rápido
- [x] Trocar o identificador do app (`com.example.acsmobile`, padrão do Flutter e recusado pela Play Store) pelo definitivo, `dev.acsdiag.app`. Adiantado para antes dos testes em vários aparelhos da Etapa 3: depois de instalar nos celulares dos testadores, uma troca vira um app novo
- [ ] Chave de assinatura própria para o APK release, guardada fora do git (hoje ele sai assinado com a chave de debug, e uma atualização só instala por cima se vier com a mesma chave)
- [ ] APK release para testadores

**Comum**

- [ ] Teste de ponta a ponta com operador e cliente reais (colegas)
- [ ] Ajustar os limites das regras de interpretação com quem tem experiência de suporte

---

## Pendências pós-MVP

| Pendência | Quando |
|---|---|
| Comparar dois diagnósticos lado a lado (D34) | Depois do MVP |
| Trocar Postgres Changes por Broadcast no Realtime | Só se houver muitos operadores simultâneos |
| Bloqueio temporário de conta após várias senhas erradas | Se o limite por IP não for suficiente |
| Adaptar para iOS (seção 4.5) | Quando houver Mac ou build na nuvem e conta Apple |
| Entrega à IXC | Se a ideia for adotada: código-fonte + guia de instalação |

---

## Pontos ainda em aberto

Detalhes que não bloqueiam o início, mas precisam de uma definição durante o desenvolvimento:

1. ~~**Domínio do e-mail interno**~~ **Resolvido em 01/11/2026:** o Supabase aceitou `12345678900@clientes.acsdiag.local` na criação manual de usuário.
2. **Limites das regras de interpretação:** validar os valores da seção 5.3.
3. **Nome do app e do painel** (identidade visual). Visual do app e do painel definido em 29/11/2026 (D43). O nome em uso é "ACS Diagnóstico".
4. **Texto do termo de uso** e da política de privacidade.
5. ~~**Pages ou Workers** na Cloudflare~~ **Resolvido em 21/11/2026:** Pages, sem arquivo de configuração no repositório (seções 6.2 e 11.3).

---

## Fontes consultadas

- Supabase — preços e limites: https://supabase.com/pricing
- Supabase — limites de tentativas do Auth: https://supabase.com/docs/guides/auth/rate-limits
- Supabase — Realtime (conceitos): https://supabase.com/docs/guides/realtime/extensions
- Supabase — Realtime, escutar mudanças do banco: https://supabase.com/docs/guides/realtime/subscribing-to-database-changes
- Supabase — Realtime Authorization: https://supabase.com/docs/guides/realtime/authorization
- GitHub Pages — limites e usos proibidos: https://docs.github.com/en/pages/getting-started-with-github-pages/github-pages-limits
- Vercel — Fair Use (Hobby não comercial): https://vercel.com/docs/limits/fair-use-guidelines
- Netlify — planos por créditos: https://www.netlify.com/changelog/netlify-pricing-update-introducing-credit-based-plans/
- Cloudflare Workers — limites: https://developers.cloudflare.com/workers/platform/limits/
- Cloudflare Pages vs Workers (out/2026): https://flaviocopes.com/cloudflare-pages-vs-workers/
- Render — plano gratuito: https://render.com/docs/free
- M-Lab — Acceptable Use Policy: https://www.measurementlab.net/aup/
- Cloudflare speedtest (motor open-source): https://github.com/cloudflare/speedtest
- Android — Wi-Fi scan e throttling: https://developer.android.com/develop/connectivity/wifi/wifi-scan
- network_info_plus: https://pub.dev/packages/network_info_plus
