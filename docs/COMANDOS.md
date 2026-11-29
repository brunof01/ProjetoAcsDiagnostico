# Comandos do projeto

> Guia rápido: qual comando usar e quando. O passo a passo de configuração do ambiente está no [`README.md`](../README.md).
>
> Os comandos rodam no terminal do VS Code (raiz do repositório) ou do Android Studio (`apps/mobile`). No PowerShell, troque `cp` por `Copy-Item` e não use `&&` para encadear comandos: rode um por vez.

## Índice

1. [Dependências](#1-dependências)
2. [Migrações (banco)](#2-migrações-banco)
3. [Edge Functions](#3-edge-functions)
4. [Contrato](#4-contrato)
5. [App (Flutter)](#5-app-flutter)
6. [Painel web](#6-painel-web)
7. [Git](#7-git)

---

## 1. Dependências

### 1.1 Na máquina (instalar uma vez)

| Ferramenta | Versão | Para quê | Como conferir |
|---|---|---|---|
| Git for Windows (inclui o Git Bash) | Atual | Controle de versão | `git --version` |
| Node.js | **22.12 ou mais nova** (LTS) | Painel web, contrato e Supabase CLI (via `npx`) | `node --version` |
| Flutter SDK | Canal `stable` (o projeto usa Dart `^3.13.5`) | App | `flutter --version` |
| Android Studio | Atual, com o plugin Flutter | Abrir e rodar o app | `flutter doctor` |
| Celular Android com depuração USB | — | Testar o app pelo cabo | `flutter devices` |
| VS Code | Atual | Painel web, Supabase e documentação | — |

**Não é preciso instalar:**
- **Supabase CLI:** roda pelo `npx supabase ...`, que baixa a versão certa sozinho.
- **Deno:** roda pelo `npx deno ...`, só para conferir os tipos das Edge Functions (seção 3).
- **Docker:** só seria necessário para um banco local; a equipe usa o projeto de desenvolvimento na nuvem.
- **Xcode / macOS:** o iOS fica fora por enquanto.

No Windows, a forma mais simples de instalar ou atualizar o Node é `winget install OpenJS.NodeJS.LTS`. Depois, feche e abra o terminal.

### 1.2 No projeto (instalar em cada pasta)

As dependências ficam declaradas no próprio projeto e são instaladas com um comando em cada pasta. Rode de novo sempre que um `git pull` mudar o arquivo de dependências.

| Pasta | Arquivo de dependências | Comando | Principais dependências |
|---|---|---|---|
| `apps/mobile` | `pubspec.yaml` | `flutter pub get` | `flutter`, `supabase_flutter` 2 (login, sessão salva no aparelho e chamadas ao Supabase), `connectivity_plus` 7 (tipo de conexão), `network_info_plus` 8 (IP local, gateway, nome e identificador do Wi-Fi), `permission_handler` 12 (pedido da localização; fica na 12 enquanto o app compilar com o Android 36, porque a 13 exige o 37), `dart_ping` 10 (ping), `wifi_scan` 0.5 (redes vizinhas), `http` 1 (IP público), `device_info_plus` 13 (fabricante, modelo e versão do sistema do celular), `package_info_plus` 10 (versão do app), `shared_preferences` 2 (tema escolhido, guardado no aparelho) e `wakelock_plus` 1 (tela acesa durante o diagnóstico); para desenvolvimento, `flutter_test` e `flutter_lints` |
| `apps/web` | `package.json` | `npm install` | `react` e `react-dom` 19, `@mantine/core`, `@mantine/hooks` e `@mantine/notifications` 9 (componentes de tela), `@supabase/supabase-js` 2 e `react-router` 8; para desenvolvimento, `vite` 8, `typescript` 7, `@vitejs/plugin-react`, `oxlint` e os tipos `@types/*` |
| `contracts` | `package.json` | `npm install` | Só para desenvolvimento: `ajv` 8 e `ajv-formats` 3 (validação dos schemas) |
| `supabase` | — | Nada a instalar | A CLI vem pelo `npx` |

As pastas geradas pela instalação (`node_modules/`, `.dart_tool/`, `build/`) ficam fora do git. Se algo parecer quebrado, apague a pasta e instale de novo.

**Dependência nova:** adicione com `npm install <pacote>` (painel ou contrato) ou `flutter pub add <pacote>` (app). Isso atualiza o arquivo de dependências e o lockfile (`package-lock.json`, `pubspec.lock`), e os dois entram no commit. No app, confira antes no pub.dev a data da última versão e a compatibilidade com Android e iOS (seção 4.6 do planejamento).

---

## 2. Migrações (banco)

Rodam na **raiz do repositório**. A CLI vem pelo `npx`, sem instalar nada: na primeira vez ela é baixada automaticamente. O `--remote` diz à CLI para usar o projeto da nuvem ligado ao repositório (2.2); ele substitui o `--linked`, que sai na próxima versão principal da CLI.

> [!CAUTION]
> Toda mudança no banco é uma **migração nova** em `supabase/migrations/`, entregue por Pull Request. Não crie nem altere tabelas, RLS ou funções direto no painel do Supabase, e nunca edite uma migração que já foi aplicada ou mergeada (2.4).

### 2.1 Consulta rápida

```bash
npx supabase migration new <nome>          # cria a migração vazia em supabase/migrations/

# Aplicar no Supabase (só o responsável pelo projeto), nesta ordem:
npx supabase migration list --remote       # 1. as migrações novas aparecem só na coluna local
npx supabase db push --remote --dry-run    # 2. simula, sem mudar nada: a lista deve ter só as novas
npx supabase db push --remote              # 3. aplica (confirme com y)
npx supabase migration list --remote       # 4. a migração nova aparece em local e remote
```

No painel do Supabase, as migrações aplicadas ficam em **Database → Migrations**, e as funções do banco em **Database → Functions**.

### 2.2 Configurar (uma vez por máquina, só o responsável)

Ligar o repositório ao projeto exige a **senha do banco**, que fica só com o responsável pelo projeto. Os colegas não precisam deste passo para criar migrações. O mesmo login e ligação servem para publicar as Edge Functions (seção 3).

| Comando | Quando usar |
|---|---|
| `npx supabase login` | Primeira vez na máquina. Abre o navegador para entrar na conta do Supabase |
| `npx supabase link --project-ref <id-do-projeto>` | Primeira vez no repositório, ou para trocar entre os projetos de desenvolvimento e demonstração. Pede a senha do banco, que fica só no seu terminal. O id está na URL do painel do Supabase (`supabase.com/dashboard/project/<id>`) |

### 2.3 Fluxo de uma migração

**Quem está fazendo a tarefa (qualquer pessoa da equipe):**

1. Atualize a `dev` e crie a branch da tarefa (`git checkout dev`, `git pull origin dev`, `git checkout -b ACS-XX`).
2. Crie o arquivo: `npx supabase migration new <nome>`. Ele aparece em `supabase/migrations/<data-hora>_<nome>.sql`, vazio. Use um nome curto em `snake_case` que diga o que muda, como `cria_sessoes_diagnostico`.
3. Escreva o SQL no arquivo. Toda tabela nova precisa de `enable row level security`, de policies e de **GRANT explícito** (`revoke` de `anon` e `authenticated`, `grant` do que for liberado, `grant all` para `service_role`). Modelo: `supabase/migrations/*_estrutura_inicial.sql`.
4. Aplique no Supabase de desenvolvimento seguindo a ordem da consulta rápida (2.1). Só o responsável pelo projeto tem a senha do banco: peça a ele, ou aplique, se for você. Confira no painel do Supabase (Database → Migrations) e avise a equipe.
5. Teste a mudança no app e no painel. Se algo estiver errado, não edite a migração aplicada: crie uma nova com a correção (2.4).
6. Com tudo funcionando, commit com a tag `[DB]` e Pull Request para a `dev`. Na descrição do PR, escreva **"tem migração de banco (já aplicada no desenvolvimento)"** e o que ela muda.

### 2.4 A migração já foi aplicada e precisa mudar

**Não edite o arquivo.** O Supabase guarda no banco a lista de versões aplicadas (o número no começo do nome do arquivo), e o `db push` só roda versões novas. Um arquivo aplicado e editado depois é ignorado, e o repositório passa a descrever um banco diferente do real.

1. Confira se ela já foi aplicada: `npx supabase migration list --remote` (aparece nas colunas local e remote).
2. Crie uma migração nova com a correção: `npx supabase migration new <nome-da-correcao>`. Para mudar uma policy, use `drop policy` e `create policy`; para coluna, `alter table`.
3. Siga o fluxo normal (2.3). No `--dry-run`, só a migração nova deve aparecer.

Se a migração ainda **não** foi aplicada em nenhum projeto nem mergeada, ainda dá para editar o próprio arquivo.

### 2.5 Estrutura × dados

| Mudança | Como fazer |
|---|---|
| Estrutura: tabela, coluna, índice, RLS, policy, GRANT, função, job | Migração (2.3) |
| Dados de configuração: nome do provedor e telefone em `configuracoes`, papel `operador` no `app_metadata`, operador de teste | SQL Editor do painel do Supabase, pelo responsável |
| Dados de teste dos colegas | Não apague; combine com a equipe |

### 2.6 Não use sem alinhar com a equipe

| Comando | Por quê |
|---|---|
| `npx supabase db reset --remote` | Apaga **todos os dados** do projeto da nuvem e recria o banco do zero |
| `npx supabase migration repair` | Altera o registro de quais migrações foram aplicadas; serve só para corrigir um histórico quebrado |
| `npx supabase db pull` | Gera uma migração a partir do que está no banco. Só faz sentido se alguém mudou o banco pelo painel, o que não deveria acontecer |

---

## 3. Edge Functions

Rodam na **raiz do repositório**. Cada função fica em `supabase/functions/<nome>/index.ts`, e o código comum a todas fica em `supabase/functions/_shared/`. As funções recebem a URL e as chaves do Supabase automaticamente; nenhuma chave vai em arquivo.

**Função nova:** crie a pasta com o `index.ts` e acrescente no fim do `supabase/config.toml`:

```toml
[functions.<nome>]
verify_jwt = true
```

O `verify_jwt = true` faz o Supabase recusar pedidos sem login antes de a função rodar. Não use `npx supabase functions new`: ele gera arquivos que o projeto não usa (`.npmrc`, `deno.json`) e o bloco com `verify_jwt = false`.

| Comando | Quando usar |
|---|---|
| `npx --yes deno check --no-lock --no-config supabase/functions/<nome>/index.ts` | Antes do commit: confere os tipos, sem precisar instalar o Deno |
| `npx supabase functions deploy --use-api` | Publica todas as funções no projeto ligado (2.2), sem Docker. **Só o responsável pelo projeto roda**, antes do PR, para a mudança ser testada no desenvolvimento, como as migrações (2.3) |
| `npx supabase functions deploy <nome> --use-api` | Publica só uma função |
| `npx supabase functions list` | Confere quais funções estão publicadas e a versão de cada uma |

---

## 4. Contrato

Rodam dentro de `contracts/`.

| Comando | Quando usar |
|---|---|
| `npm install` | Primeira vez, ou quando o `package.json` do contrato mudar |
| `npm run validar` | Depois de mudar qualquer schema ou exemplo em `contracts/`, antes do commit. Falha se um exemplo válido não passar ou se um inválido passar. A verificação do PR roda o mesmo |

As regras do contrato estão em [`CONVENCOES.md`](CONVENCOES.md).

---

## 5. App (Flutter)

Rodam dentro de `apps/mobile` (terminal do Android Studio).

| Comando | Quando usar |
|---|---|
| `cp env.example.json env.json` | Primeira vez: cria o arquivo de chaves. Preencha com a URL e a publishable key do Supabase |
| `flutter pub get` | Primeira vez, depois de um `git pull` que mudou o `pubspec.yaml`, ou quando o Android Studio reclamar de pacote faltando |
| `flutter devices` | Conferir se o celular conectado pelo cabo foi reconhecido |
| `flutter run --dart-define-from-file=env.json` | Rodar o app no celular pelo terminal (equivale ao botão **Run** do Android Studio) |
| `flutter analyze` | Antes do commit: aponta erros e avisos no código. A verificação do PR roda o mesmo |
| `flutter test` | Antes do commit: roda os testes automatizados. A verificação do PR roda o mesmo |
| `flutter build apk --release --dart-define-from-file=env.json` | Gerar o APK para testadores ou para medir velocidade de verdade (a versão de debug distorce o teste). O arquivo sai em `build/app/outputs/flutter-apk/app-release.apk` |
| `flutter clean` e depois `flutter pub get` | Quando o build falhar com erro estranho depois de trocar de branch ou atualizar o Flutter |
| `flutter pub outdated` | Ver quais pacotes têm versão nova. Atualizar pacote é uma tarefa própria, com teste no celular |
| `flutter --version` | Depois de atualizar o Flutter (`flutter upgrade`): troque o número em `flutter-version` no `.github/workflows/verificacao.yml`, para a verificação do PR usar a mesma versão |

---

## 6. Painel web

Rodam dentro de `apps/web` (terminal do VS Code).

| Comando | Quando usar |
|---|---|
| `cp .env.example .env.local` | Primeira vez: cria o arquivo de chaves. Preencha com a URL e a publishable key do Supabase |
| `npm install` | Primeira vez, ou depois de um `git pull` que mudou o `package.json` |
| `npm run dev` | Rodar o painel em `http://localhost:5173` enquanto desenvolve. Depois de mudar o `.env.local`, pare com `Ctrl + C` e rode de novo |
| `npm run lint` | Antes do commit: aponta problemas no código. A verificação do PR roda o mesmo |
| `npm run build` | Antes do commit, para conferir que o painel compila. A verificação do PR e a Cloudflare, ao publicar, rodam o mesmo build |
| `npm run preview` | Abrir localmente o resultado do `npm run build`, para conferir a versão de produção |

---

## 7. Git

O fluxo completo, com as regras e a abertura do Pull Request, está no [`README.md`](../README.md#fluxo-de-trabalho-diário).

| Comando | Quando usar |
|---|---|
| `git checkout dev` e `git pull origin dev` | Antes de começar qualquer tarefa |
| `git checkout -b ACS-XX` | Criar a branch da tarefa, com o ID do cartão, a partir da `dev` atualizada |
| `git branch --show-current` | Conferir a branch antes de commitar ou dar push |
| `git status` | Antes de cada commit: conferir que `.env.local` e `env.json` **não** aparecem |
| `git add <pastas da área>` e `git commit -m "ACS-XX [ÁREA] descrição"` | Até 3 commits por tarefa, um por área: `[BACK]` (`supabase/functions supabase/config.toml`), `[FRONT]` (`apps/web apps/mobile`) e `[DB]` (`supabase/migrations supabase/seed.sql contracts`). Cada doc vai no commit da área que descreve ([`README.md`](../README.md#padrão-de-commits)) |
| `git push -u origin ACS-XX` | Enviar a **sua** branch. Nunca `main` nem `dev` |
| (nenhum comando) | Ao abrir o PR para a `dev`, o GitHub roda sozinho a verificação do app, do painel e do contrato. PR com ✗ não é mergeado ([`README.md`](../README.md#pull-request-e-revisão)) |
| `git log --oneline dev..HEAD` | Ver os commits da sua branch que ainda não estão na `dev` |
