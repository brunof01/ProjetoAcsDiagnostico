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

### Configurar (uma vez por máquina)

| Comando | Quando usar |
|---|---|
| `npx supabase login` | Primeira vez na máquina. Abre o navegador para entrar na conta do Supabase |
| `npx supabase link --project-ref <id-do-projeto>` | Primeira vez no repositório, ou para trocar entre os projetos de desenvolvimento e demonstração. Pede a **senha do banco**, que fica só no seu terminal. O id está na URL do painel do Supabase (`supabase.com/dashboard/project/<id>`) |

### Criar uma migração

| Comando | Quando usar |
|---|---|
| `npx supabase migration new <nome>` | Para qualquer mudança no banco: tabela, coluna, índice, RLS, GRANT, função. Cria `supabase/migrations/<data-hora>_<nome>.sql` vazio para você escrever o SQL. Use um nome curto em `snake_case`, como `cria_sessoes_diagnostico` |

Toda tabela nova precisa de `enable row level security`, de policies e de **GRANT explícito** para `authenticated` e `service_role`. A primeira migração (`supabase/migrations/*_estrutura_inicial.sql`) é o modelo.

### Conferir e aplicar

| Comando | Quando usar |
|---|---|
| `npx supabase migration list` | Ver quais migrações existem no repositório e quais já foram aplicadas no projeto ligado. Use antes de aplicar e quando houver dúvida se o banco está em dia |
| `npx supabase db push --dry-run` | **Sempre antes de aplicar.** Mostra quais migrações seriam aplicadas, sem mudar nada |
| `npx supabase db push` | Aplica no projeto ligado as migrações que ainda não rodaram. **Só o responsável pelo projeto roda**, depois do merge na `dev` |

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
