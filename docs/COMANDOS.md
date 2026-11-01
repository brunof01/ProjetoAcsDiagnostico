# Comandos do projeto

> Guia rápido: qual comando usar e quando. O passo a passo de configuração do ambiente está no [`README.md`](../README.md).
>
> Os comandos rodam no terminal do VS Code (raiz do repositório) ou do Android Studio (`apps/mobile`). No PowerShell, troque `cp` por `Copy-Item` e não use `&&` para encadear comandos: rode um por vez.

## Índice

1. [Supabase (banco)](#1-supabase-banco)
2. [Contrato](#2-contrato)
3. [App (Flutter)](#3-app-flutter)
4. [Painel web](#4-painel-web)
5. [Git](#5-git)

---

## 1. Supabase (banco)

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

## 2. Contrato

Rodam dentro de `contracts/`.

| Comando | Quando usar |
|---|---|
| `npm install` | Primeira vez, ou quando o `package.json` do contrato mudar |
| `npm run validar` | Depois de mudar qualquer schema ou exemplo em `contracts/`, antes do commit. Falha se um exemplo válido não passar ou se um inválido passar |

As regras do contrato estão em [`CONVENCOES.md`](CONVENCOES.md).

---

## 3. App (Flutter)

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

## 4. Painel web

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

## 5. Git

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
