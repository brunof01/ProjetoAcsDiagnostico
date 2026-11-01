# Comandos do projeto

> Guia rápido: qual comando usar e quando. O passo a passo de configuração do ambiente está no [`README.md`](../README.md).
>
> Os comandos rodam no terminal do VS Code (raiz do repositório) ou do Android Studio (`apps/mobile`). No PowerShell, troque `cp` por `Copy-Item` e não use `&&` para encadear comandos: rode um por vez.

## Índice

1. [Dependências](#1-dependências)
2. [Supabase (banco)](#2-supabase-banco)
3. [Contrato](#3-contrato)
4. [App (Flutter)](#4-app-flutter)
5. [Painel web](#5-painel-web)
6. [Git](#6-git)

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
- **Docker:** só seria necessário para um banco local; a equipe usa o projeto de desenvolvimento na nuvem.
- **Xcode / macOS:** o iOS fica fora por enquanto.

No Windows, a forma mais simples de instalar ou atualizar o Node é `winget install OpenJS.NodeJS.LTS`. Depois, feche e abra o terminal.

### 1.2 No projeto (instalar em cada pasta)

As dependências ficam declaradas no próprio projeto e são instaladas com um comando em cada pasta. Rode de novo sempre que um `git pull` mudar o arquivo de dependências.

| Pasta | Arquivo de dependências | Comando | Principais dependências |
|---|---|---|---|
| `apps/mobile` | `pubspec.yaml` | `flutter pub get` | `flutter`, `cupertino_icons`; para desenvolvimento, `flutter_test` e `flutter_lints` |
| `apps/web` | `package.json` | `npm install` | `react` e `react-dom` 19; para desenvolvimento, `vite` 8, `typescript` 7, `@vitejs/plugin-react`, `oxlint` e os tipos `@types/*` |
| `contracts` | `package.json` | `npm install` | Só para desenvolvimento: `ajv` 8 e `ajv-formats` 3 (validação dos schemas) |
| `supabase` | — | Nada a instalar | A CLI vem pelo `npx` |

As pastas geradas pela instalação (`node_modules/`, `.dart_tool/`, `build/`) ficam fora do git. Se algo parecer quebrado, apague a pasta e instale de novo.

**Dependência nova:** adicione com `npm install <pacote>` (painel ou contrato) ou `flutter pub add <pacote>` (app). Isso atualiza o arquivo de dependências e o lockfile (`package-lock.json`, `pubspec.lock`), e os dois entram no commit. No app, confira antes no pub.dev a data da última versão e a compatibilidade com Android e iOS (seção 4.6 do planejamento).

---

## 2. Supabase (banco)

Rodam na **raiz do repositório**. A CLI vem pelo `npx`, sem instalar nada: na primeira vez ela é baixada automaticamente.

> [!CAUTION]
> Toda mudança no banco é uma **migração nova** em `supabase/migrations/`, entregue por Pull Request. Não crie nem altere tabelas, RLS ou funções direto no painel do Supabase, e nunca edite uma migração que já foi mergeada.

### 2.1 Configurar (uma vez por máquina, só o responsável)

Ligar o repositório ao projeto exige a **senha do banco**, que fica só com o responsável pelo projeto. Os colegas não precisam deste passo para criar migrações.

| Comando | Quando usar |
|---|---|
| `npx supabase login` | Primeira vez na máquina. Abre o navegador para entrar na conta do Supabase |
| `npx supabase link --project-ref <id-do-projeto>` | Primeira vez no repositório, ou para trocar entre os projetos de desenvolvimento e demonstração. Pede a senha do banco, que fica só no seu terminal. O id está na URL do painel do Supabase (`supabase.com/dashboard/project/<id>`) |

### 2.2 Fluxo de uma migração

**Quem está fazendo a tarefa (qualquer pessoa da equipe):**

1. Atualize a `dev` e crie a branch da tarefa (`git checkout dev`, `git pull origin dev`, `git checkout -b ACS-XX`).
2. Crie o arquivo: `npx supabase migration new <nome>`. Ele aparece em `supabase/migrations/<data-hora>_<nome>.sql`, vazio. Use um nome curto em `snake_case` que diga o que muda, como `cria_sessoes_diagnostico`.
3. Escreva o SQL no arquivo. Toda tabela nova precisa de `enable row level security`, de policies e de **GRANT explícito** (`revoke` de `anon` e `authenticated`, `grant` do que for liberado, `grant all` para `service_role`). Modelo: `supabase/migrations/*_estrutura_inicial.sql`.
4. Commit com a tag `[BACKEND]` e Pull Request para a `dev`. Na descrição do PR, escreva **"tem migração de banco"** e o que ela muda.

**O responsável pelo projeto, depois do merge na `dev`:**

5. Atualize a `dev` local: `git checkout dev` e `git pull origin dev`.
6. Confira o que está pendente: `npx supabase migration list --linked`. As migrações novas aparecem só na coluna local.
7. Simule: `npx supabase db push --linked --dry-run`. A lista deve ter **só** as migrações novas do PR.
8. Aplique: `npx supabase db push --linked`.
9. Confira no painel do Supabase (Table Editor ou SQL Editor) que a mudança está lá e avise a equipe.

### 2.3 Comandos

| Comando | Quando usar |
|---|---|
| `npx supabase migration new <nome>` | Para qualquer mudança de estrutura no banco: tabela, coluna, índice, RLS, GRANT, função |
| `npx supabase migration list --linked` | Ver quais migrações existem no repositório e quais já foram aplicadas no projeto ligado. Use antes de aplicar e antes de mexer numa migração |
| `npx supabase db push --linked --dry-run` | **Sempre antes de aplicar.** Mostra quais migrações seriam aplicadas, sem mudar nada |
| `npx supabase db push --linked` | Aplica no projeto ligado as migrações que ainda não rodaram. **Só o responsável pelo projeto roda**, depois do merge na `dev` |

O `--linked` diz à CLI para usar o projeto da nuvem. Hoje ele já é o padrão, mas a próxima versão principal da CLI vai passar a usar um banco local por padrão.

### 2.4 A migração já foi aplicada e precisa mudar

**Não edite o arquivo.** O Supabase guarda no banco a lista de versões aplicadas (o número no começo do nome do arquivo), e o `db push` só roda versões novas. Um arquivo aplicado e editado depois é ignorado, e o repositório passa a descrever um banco diferente do real.

1. Confira se ela já foi aplicada: `npx supabase migration list --linked` (aparece nas colunas local e remote).
2. Crie uma migração nova com a correção: `npx supabase migration new <nome-da-correcao>`. Para mudar uma policy, use `drop policy` e `create policy`; para coluna, `alter table`.
3. Siga o fluxo normal (2.2). No `--dry-run`, só a migração nova deve aparecer.

Se a migração ainda **não** foi aplicada em nenhum projeto nem mergeada, ainda dá para editar o próprio arquivo.

### 2.5 Estrutura × dados

| Mudança | Como fazer |
|---|---|
| Estrutura: tabela, coluna, índice, RLS, policy, GRANT, função, job | Migração (2.2) |
| Dados de configuração: nome do provedor e telefone em `configuracoes`, papel `operador` no `app_metadata`, operador de teste | SQL Editor do painel do Supabase, pelo responsável |
| Dados de teste dos colegas | Não apague; combine com a equipe |

### Não use sem alinhar com a equipe

| Comando | Por quê |
|---|---|
| `npx supabase db reset --linked` | Apaga **todos os dados** do projeto da nuvem e recria o banco do zero |
| `npx supabase migration repair` | Altera o registro de quais migrações foram aplicadas; serve só para corrigir um histórico quebrado |
| `npx supabase db pull` | Gera uma migração a partir do que está no banco. Só faz sentido se alguém mudou o banco pelo painel, o que não deveria acontecer |

---

## 3. Contrato

Rodam dentro de `contracts/`.

| Comando | Quando usar |
|---|---|
| `npm install` | Primeira vez, ou quando o `package.json` do contrato mudar |
| `npm run validar` | Depois de mudar qualquer schema ou exemplo em `contracts/`, antes do commit. Falha se um exemplo válido não passar ou se um inválido passar |

As regras do contrato estão em [`CONVENCOES.md`](CONVENCOES.md).

---

## 4. App (Flutter)

Rodam dentro de `apps/mobile` (terminal do Android Studio).

| Comando | Quando usar |
|---|---|
| `cp env.example.json env.json` | Primeira vez: cria o arquivo de chaves. Preencha com a URL e a publishable key do Supabase |
| `flutter pub get` | Primeira vez, depois de um `git pull` que mudou o `pubspec.yaml`, ou quando o Android Studio reclamar de pacote faltando |
| `flutter devices` | Conferir se o celular conectado pelo cabo foi reconhecido |
| `flutter run --dart-define-from-file=env.json` | Rodar o app no celular pelo terminal (equivale ao botão **Run** do Android Studio) |
| `flutter analyze` | Antes do commit: aponta erros e avisos no código |
| `flutter test` | Antes do commit: roda os testes automatizados |
| `flutter build apk --release --dart-define-from-file=env.json` | Gerar o APK para testadores ou para medir velocidade de verdade (a versão de debug distorce o teste). O arquivo sai em `build/app/outputs/flutter-apk/app-release.apk` |
| `flutter clean` e depois `flutter pub get` | Quando o build falhar com erro estranho depois de trocar de branch ou atualizar o Flutter |
| `flutter pub outdated` | Ver quais pacotes têm versão nova. Atualizar pacote é uma tarefa própria, com teste no celular |

---

## 5. Painel web

Rodam dentro de `apps/web` (terminal do VS Code).

| Comando | Quando usar |
|---|---|
| `cp .env.example .env.local` | Primeira vez: cria o arquivo de chaves. Preencha com a URL e a publishable key do Supabase |
| `npm install` | Primeira vez, ou depois de um `git pull` que mudou o `package.json` |
| `npm run dev` | Rodar o painel em `http://localhost:5173` enquanto desenvolve. Depois de mudar o `.env.local`, pare com `Ctrl + C` e rode de novo |
| `npm run lint` | Antes do commit: aponta problemas no código |
| `npm run build` | Antes do commit, para conferir que o painel compila. É o mesmo build que a Cloudflare roda ao publicar |
| `npm run preview` | Abrir localmente o resultado do `npm run build`, para conferir a versão de produção |

---

## 6. Git

O fluxo completo, com as regras e a abertura do Pull Request, está no [`README.md`](../README.md#fluxo-de-trabalho-diário).

| Comando | Quando usar |
|---|---|
| `git checkout dev` e `git pull origin dev` | Antes de começar qualquer tarefa |
| `git checkout -b ACS-XX` | Criar a branch da tarefa, com o ID do cartão, a partir da `dev` atualizada |
| `git branch --show-current` | Conferir a branch antes de commitar ou dar push |
| `git status` | Antes de cada commit: conferir que `.env.local` e `env.json` **não** aparecem |
| `git add <pasta>` e `git commit -m "ACS-XX [ÁREA] descrição"` | Um commit por área (`[MOBILE]`, `[WEB]`, `[BACKEND]`, `[CONTRATO]`, `[DOCS]`) |
| `git push -u origin ACS-XX` | Enviar a **sua** branch. Nunca `main` nem `dev` |
| `git log --oneline dev..HEAD` | Ver os commits da sua branch que ainda não estão na `dev` |
