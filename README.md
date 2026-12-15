# ACS: Diagnóstico de Conectividade

> [!NOTE]
> **Projeto acadêmico** de autoria de **Bruno Eduardo Fortes**, desenvolvido em colaboração com colegas de equipe.
> O repositório era privado e passou a ser público em **14/12/2026**.

Sistema para ajudar o **suporte técnico de provedores de internet** a diagnosticar problemas de rede dos clientes. São duas partes que trabalham juntas:

- **App Android (Flutter):** o cliente entra com CPF e senha, faz um **teste rápido** de velocidade ou um **diagnóstico com código** de 6 dígitos, que envia os resultados ao suporte.
- **Painel web (React):** o operador cadastra clientes, gera o código do atendimento e acompanha os resultados **chegando ao vivo**.

O backend é o **Supabase** (banco, login, regras de acesso e tempo real). Não há servidor próprio.

> [!IMPORTANT]
> As decisões, a arquitetura e o roadmap do projeto estão em **[`docs/PLANEJAMENTO.md`](docs/PLANEJAMENTO.md)**. Ele é a fonte da verdade: leia antes de começar e, se algo neste guia conflitar com ele, o planejamento vale.

Este guia explica, passo a passo, como configurar seu ambiente e como trabalhar no código **sem quebrar nada**.

---

## Índice

1. [Regras de ouro](#regras-de-ouro)
2. [Estrutura de pastas](#estrutura-de-pastas)
3. [Pré-requisitos](#pré-requisitos)
4. [Configuração inicial (só uma vez)](#configuração-inicial-só-uma-vez)
5. [Rodar o painel web (VS Code)](#rodar-o-painel-web-vs-code)
6. [Rodar o app (Android Studio)](#rodar-o-app-android-studio)
7. [Banco de dados (Supabase)](#banco-de-dados-supabase)
8. [Ver a branch atual no terminal (Windows)](#ver-a-branch-atual-no-terminal-windows)
9. [Fluxo de trabalho diário](#fluxo-de-trabalho-diário)
10. [Padrão de commits](#padrão-de-commits)
11. [Pull Request e revisão](#pull-request-e-revisão)
12. [Usando o Claude Code](#usando-o-claude-code)
13. [Problemas comuns](#problemas-comuns)
14. [Cola rápida (cheat sheet)](#cola-rápida-cheat-sheet)

---

## Regras de ouro

> [!CAUTION]
> **NUNCA, EM HIPÓTESE ALGUMA, FAÇA COMMIT OU PUSH DIRETO NA `main`.**
> A `main` é a **produção**. Tudo que chega nela passa por Pull Request e revisão.

| # | Regra | Por quê |
|---|-------|---------|
| 1 | **Nunca** commitar ou dar push na `main` | A `main` é produção |
| 2 | Sempre **atualizar a `dev`** antes de começar | Evita conflitos e trabalho em cima de código velho |
| 3 | Sempre criar uma **branch nova com o ID do cartão** (ex: `ACS-01`) | Rastreabilidade: cada branch = uma tarefa |
| 4 | Commits sempre no **padrão definido** (veja [aqui](#padrão-de-commits)) | Histórico limpo e fácil de entender |
| 5 | Push **somente na sua branch** | Protege `main` e `dev` |
| 6 | Todo código entra via **Pull Request** e **aguarda revisão** | Qualidade e segurança |
| 7 | **Nunca** commitar chaves ou senhas (`.env.local`, `env.json`) | Esses arquivos ficam só na sua máquina |
| 8 | Mudanças no banco **só por migração** em `supabase/migrations/`, via PR | Todos usam o mesmo banco de desenvolvimento |

---

## Estrutura de pastas

O projeto é um **monorepo**: app, painel, banco e documentação ficam no mesmo repositório.

```
ACS/
├── README.md               → este guia
├── CLAUDE.md               → regras do projeto para o Claude Code
├── apps/
│   ├── mobile/             → app Flutter (abrir no Android Studio)
│   │   └── env.example.json
│   └── web/                → painel React + Vite + TypeScript (abrir no VS Code)
│       └── .env.example
├── supabase/
│   ├── migrations/         → mudanças no banco (tabelas, regras de acesso, funções)
│   ├── functions/          → Edge Functions (criar cliente, resetar senha...)
│   ├── seed.sql            → dados de teste (só banco local)
│   └── config.toml         → configuração da Supabase CLI
├── contracts/              → formato do JSON que o app envia em cada teste
│   ├── schemas/
│   └── examples/
└── docs/
    ├── PLANEJAMENTO.md     → decisões, arquitetura e roadmap
    ├── CONVENCOES.md       → regras do contrato e dos comentários no código
    └── COMANDOS.md         → dependências e comandos de cada parte, e quando usar
```

| Pasta | Onde abrir |
|-------|-----------|
| `apps/mobile` | **Android Studio** (abra só essa pasta) |
| Todo o resto | **VS Code**, aberto na raiz (`ACS/`) |

> [!TIP]
> Dúvida sobre qual comando usar? Veja o **[`docs/COMANDOS.md`](docs/COMANDOS.md)**. As regras de formato do contrato e dos comentários estão no **[`docs/CONVENCOES.md`](docs/CONVENCOES.md)**.

---

## Pré-requisitos

| Ferramenta | Para quê | Como conferir |
|-----------|----------|---------------|
| **Git for Windows** (inclui o Git Bash) | Controle de versão | `git --version` |
| **VS Code** | Painel web, Supabase e documentação | — |
| **Node.js** 22.12 ou mais nova (LTS) | Painel web, contrato e Supabase CLI | `node --version` |
| **Android Studio** + **Flutter SDK** | Rodar o app | `flutter doctor` |
| Celular **Android** com depuração USB ativada | Testar o app | Aparece em `flutter devices` |

> [!TIP]
> Rode `flutter doctor` e resolva o que aparecer com ❌ antes de continuar. Não é preciso ter nada de iOS instalado.

---

## Configuração inicial (só uma vez)

### 1. Configure seu nome e e-mail no Git

Isso identifica seus commits. Use o mesmo e-mail da sua conta do GitHub:

```bash
git config --global user.name "Seu Nome"
git config --global user.email "seu@email.com"
```

### 2. Clone o repositório

```bash
git clone https://github.com/brunof01/ProjetoAcsDiagnostico.git ACS
cd ACS
```

> [!NOTE]
> O repositório é público: qualquer pessoa pode clonar, mas só colaboradores convidados conseguem enviar alterações. Se o nome do repositório mudar, o GitHub redireciona o endereço antigo.

### 3. Entre na branch `dev`

Depois de clonar, **vá para a `dev`** e confira:

```bash
git checkout dev
git branch --show-current
```

### 4. Configure as chaves do Supabase

Os dois projetos precisam de dois valores do Supabase: a **URL do projeto** e a **publishable key**. **Peça esses valores ao responsável pelo projeto.**

> [!CAUTION]
> Os arquivos com os valores reais (`.env.local` e `env.json`) **nunca vão para o GitHub**. Eles já estão no `.gitignore`.
> A **secret key** do Supabase **nunca** é usada em nenhum arquivo do projeto. Se alguém pedir para colocá-la em algum lugar, não coloque.

**Painel web:** copie o arquivo de exemplo e preencha os valores.

```bash
cd apps/web
cp .env.example .env.local
```

```
VITE_SUPABASE_URL=https://SEU_ID.supabase.co
VITE_SUPABASE_PUBLISHABLE_KEY=sb_publishable_...
```

**App:** copie o arquivo de exemplo e preencha os valores.

```bash
cd apps/mobile
cp env.example.json env.json
```

```json
{
  "SUPABASE_URL": "https://SEU_ID.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "sb_publishable_..."
}
```

> [!TIP]
> No PowerShell, troque `cp` por `Copy-Item`.

### 5. Acesso aos serviços

Peça ao responsável para ser **convidado** nos serviços de que você precisar. Ninguém compartilha senha de conta.

| Serviço | Quando precisa |
|---------|----------------|
| **GitHub** (colaborador do repositório) | Sempre |
| **Supabase** (membro da organização) | Para ver o banco, os usuários e os logs |
| **Cloudflare** (membro da conta) | Só para mexer na publicação do painel |

---

## Rodar o painel web (VS Code)

1. Abra a pasta **raiz** (`ACS/`) no VS Code.
2. No terminal:

```bash
cd apps/web
npm install        # só na primeira vez ou quando o package.json mudar
npm run dev
```

3. Abra o endereço que aparecer no terminal (normalmente `http://localhost:5173`).
4. Entre com um usuário **operador** de teste (peça ao responsável).

> [!NOTE]
> O painel roda na sua máquina, mas conversa com o Supabase na nuvem. A versão publicada fica na Cloudflare e é atualizada a partir da `main`.

---

## Rodar o app (Android Studio)

### Primeira vez

1. No Android Studio: **File → Open** e escolha **só a pasta `apps/mobile`**.
2. Rode no terminal do Android Studio:

```bash
flutter pub get
```

3. Confira o botão **Run**: a configuração **main.dart** já vem pronta no repositório (`apps/mobile/.run/`) e lê as chaves do `env.json`.
   - **Run → Edit Configurations...** → **main.dart**.
   - Em **Additional run args** deve aparecer `--dart-define-from-file=env.json`.
   - Se a configuração não aparecer, crie uma do tipo **Flutter** apontando para `lib/main.dart` e coloque esse argumento.
4. Ao rodar, a tela inicial mostra `SUPABASE_URL` e `SUPABASE_PUBLISHABLE_KEY` como **configurada**. Se aparecer "não configurada", confira o `env.json` e o argumento acima.

### No dia a dia

1. Conecte o celular pelo cabo USB (com a **depuração USB** ativada).
2. Escolha o celular na lista de dispositivos, no topo do Android Studio.
3. Clique em **Run** (▶).

O app é instalado no celular e conversa direto com o Supabase pela internet do celular. O PC só é necessário para instalar e ver os logs.

### Gerar o APK para testadores

```bash
flutter build apk --release --dart-define-from-file=env.json
```

O arquivo fica em `apps/mobile/build/app/outputs/flutter-apk/app-release.apk`. Envie por WhatsApp, Drive ou link. A pessoa baixa e permite "instalar apps desta fonte".

> [!IMPORTANT]
> Para medir velocidade, use sempre a **versão release** (APK acima). A versão de debug (botão Run) é mais lenta e distorce o teste de velocidade.

---

## Banco de dados (Supabase)

Todos usam o **mesmo projeto Supabase de desenvolvimento**. Por isso:

> [!CAUTION]
> **Não crie nem altere tabelas, colunas, regras de acesso (RLS) ou funções direto no painel do Supabase.**
> Toda mudança no banco é um arquivo SQL novo em `supabase/migrations/`, entregue por Pull Request como qualquer código.

- Cada migração é um arquivo novo, criado com `npx supabase migration new <nome>` (na raiz), que coloca data e hora no nome. **Nunca edite uma migração que já foi aplicada ou mergeada**; crie outra.
- Toda tabela nova precisa de **RLS ligado** e de **GRANT explícito** (o projeto não libera tabelas novas automaticamente). Os detalhes estão na seção 7 do [planejamento](docs/PLANEJAMENTO.md), e a primeira migração (`supabase/migrations/*_estrutura_inicial.sql`) serve de modelo.
- **Antes do PR**, o responsável pelo projeto aplica a migração no Supabase de desenvolvimento com `npx supabase db push --remote --dry-run` (confere) e `npx supabase db push --remote` (aplica), e a mudança é testada no app e no painel. O PR só sobe com tudo funcionando. Migração já aplicada não se edita: a correção vira uma migração nova. Os comandos e quando usar cada um estão no [`docs/COMANDOS.md`](docs/COMANDOS.md#21-consulta-rápida).
- Ver dados e usuários no painel do Supabase pode. Apagar dados de teste dos colegas, não.

---

## Ver a branch atual no terminal (Windows)

Para evitar commits na branch errada, **configure seu terminal para mostrar o nome da branch o tempo todo**. Escolha **uma** das opções abaixo.

> [!TIP]
> Se estiver em dúvida, use a **Opção 1 ou 2 (Git Bash)**. Não exige nenhuma configuração.

### Opção 1: Git Bash Here (mais simples)

O Git Bash já vem instalado junto com o Git for Windows e mostra a branch automaticamente.

1. Abra a pasta do projeto no Explorador de Arquivos (ex: `ACS`).
2. Clique com o **botão direito** em um espaço vazio da pasta.
3. Escolha **Open Git Bash here**.
    - No Windows 11, pode ser necessário clicar antes em **Mostrar mais opções**.
4. A branch aparece entre parênteses, ao lado do caminho:

```
usuario@pc MINGW64 /c/ACS (dev)
$
```

### Opção 2: Git Bash dentro do VS Code ou do Android Studio

Assim você tem o terminal com a branch visível sem sair do editor.

**VS Code**

1. Pressione `Ctrl + Shift + P`.
2. Digite e selecione **Terminal: Select Default Profile**.
3. Escolha **Git Bash**.
4. Abra um terminal novo com `Ctrl + '` (ou menu **Terminal → New Terminal**).

Também é possível trocar na hora: no painel do terminal, clique na **setinha ao lado do `+`** e escolha **Git Bash**.

**Android Studio**

1. **File → Settings → Tools → Terminal**.
2. Em **Shell path**, coloque `C:\Program Files\Git\bin\bash.exe` (ajuste se o Git estiver instalado em outro lugar).
3. Clique em **OK** e abra uma aba nova do terminal.

> [!NOTE]
> Se **Git Bash** não aparecer na lista do VS Code, o Git for Windows não está instalado ou o VS Code foi
> aberto antes da instalação. Instale o Git, feche e abra o VS Code novamente.

### Opção 3: PowerShell com posh-git

Se você prefere continuar no PowerShell (que é o terminal padrão do VS Code no Windows):

**1. Instale o módulo:**

```powershell
Install-Module posh-git -Scope CurrentUser -Force
```

**2. Crie o arquivo de perfil (se ainda não existir) e abra:**

```powershell
New-Item -Path $PROFILE -Type File -Force
notepad $PROFILE
```

**3. Adicione esta linha no arquivo, salve e feche:**

```powershell
Import-Module posh-git
```

**4. Se aparecer erro de execução de scripts, rode uma vez:**

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
```

**5. Feche e abra o terminal de novo.** O prompt passa a mostrar a branch e o estado do repositório:

```
C:\ACS [dev ≡]>
```

### Opção 4: Prompt manual no PowerShell (sem instalar nada)

Mesmo caminho do perfil da Opção 3 (`notepad $PROFILE`), mas colando esta função no arquivo:

```powershell
function prompt {
    $branch = git branch --show-current 2>$null
    $path = (Get-Location).Path
    if ($branch) { "$path [$branch]> " } else { "$path> " }
}
```

Salve, feche e abra o terminal de novo. Resultado:

```
C:\ACS [dev]>
```

### Sem configurar nada: comandos e atalhos

| Como | O que faz |
|------|-----------|
| `git branch --show-current` | Mostra só o nome da branch atual |
| `git status` | Mostra a branch e os arquivos alterados |
| Canto inferior esquerdo do VS Code | Exibe a branch atual o tempo todo |
| Canto inferior direito do Android Studio | Exibe a branch atual o tempo todo |

> [!WARNING]
> O **CMD** (Prompt de Comando clássico) não mostra a branch. Use Git Bash ou PowerShell.

---

## Fluxo de trabalho diário

Visão geral do caminho que o seu código percorre:

```mermaid
flowchart LR
    A[Atualizar dev] --> B[Criar branch ACS-XX]
    B --> C[Programar]
    C --> D[Commit]
    D --> E[Push da branch]
    E --> F[Abrir Pull Request para dev]
    F --> G[Revisão]
    G --> H[Merge na dev]
    H --> I[dev vira main = produção]
```

### Passo 1: Atualize a `dev`

**Sempre** faça isso antes de começar uma tarefa nova:

```bash
git checkout dev
git pull origin dev
```

### Passo 2: Crie uma branch com o ID do cartão

O nome da branch é **exatamente o ID do cartão** da tarefa:

```bash
git checkout -b ACS-01
```

> [!IMPORTANT]
> Crie a branch **a partir da `dev` atualizada** (Passo 1). Nunca a partir da `main`.

### Passo 3: Programe e confira suas alterações

```bash
git status      # arquivos alterados
git diff        # o que mudou em cada arquivo
```

Antes do commit, rode a verificação da parte que você mexeu. São os mesmos comandos que o PR roda, então se passar aqui passa lá:

| Mexeu em | Rode (na pasta da parte) |
|---|---|
| `apps/mobile` | `flutter analyze && flutter test` |
| `apps/web` | `npm run lint && npm run build` |
| `contracts` | `npm run validar` |

> [!WARNING]
> Antes do commit, confira no `git status` se **não** aparecem `.env.local` nem `env.json`. Se aparecerem, pare e avise a equipe.

### Passo 4: Faça o commit

Um commit para cada área que a tarefa mexeu (até 3; veja o [padrão de commits](#padrão-de-commits)). Adicione só as pastas daquela área e os docs que falam dela:

```bash
git add apps/web apps/mobile
git commit -m "ACS-01 [FRONT] Criado tela de login"
```

Se a tarefa também mexeu nas outras áreas, repita: `git add supabase/functions supabase/config.toml` com `[BACK]` e `git add supabase/migrations contracts` com `[DB]`.

> [!TIP]
> Se um mesmo arquivo de doc tem trechos de áreas diferentes, coloque cada trecho no commit da sua área com `git add -p <arquivo>` ou, no VS Code, selecionando as linhas e usando **Stage Selected Ranges**.

### Passo 5: Envie sua branch (NUNCA a main!)

```bash
git push -u origin ACS-01
```

> [!WARNING]
> Antes de dar push, **confira o nome da branch** no comando. O push é sempre na
> **branch que você criou**. Se o comando tiver `main` ou `dev`, **pare**.

### Passo 6: Abra o Pull Request

Veja a seção [Pull Request e revisão](#pull-request-e-revisão) abaixo.

> [!IMPORTANT]
> Ao criar o PR, confira se a base é a `dev`. Se vier `main`, **troque para `dev`.**

---

## Padrão de commits

### Formato

```
<ID-DO-CARTÃO> [<ÁREA>] <descrição do que foi feito>
```

### Áreas

Cada tarefa tem **até 3 commits**, um para cada área que ela mexeu:

| Tag | O que entra |
|-----|-------------|
| `[BACK]` | Edge Functions: `supabase/functions/` e `supabase/config.toml` |
| `[FRONT]` | Painel e app: `apps/web` e `apps/mobile` |
| `[DB]` | Banco e formato dos dados: `supabase/migrations/`, `supabase/seed.sql` e `contracts/` |

> [!TIP]
> **A documentação vai no commit da área que ela descreve.** Exemplo: os comandos das Edge Functions entram no `[BACK]`, as dependências do painel no `[FRONT]` e as regras de migração no `[DB]`. Mudança de doc que não é de nenhuma área (regras de equipe, visão geral) vai no commit da área principal da tarefa.

### Exemplos

**Certo**

```
ACS-01 [FRONT] Criado tela de login
ACS-07 [FRONT] Corrigido erro no cadastro de cliente
ACS-09 [DB] Criado tabela de sessões de diagnóstico
ACS-09 [BACK] Criado função de gerar código
ACS-10 [DB] Adicionado campo de canal no teste de Wi-Fi
```

**Errado**

```
arrumei umas coisas
tela de login
ACS-01 criado tela      ← faltou a tag de área
```

> [!TIP]
> Descreva **o que foi feito**, de forma curta e clara. Quem ler o histórico daqui a seis meses agradece.

---

## Pull Request e revisão

> [!CAUTION]
> Todo Pull Request de tarefa deve ter **base: `dev`**. Um PR apontando para a `main` é um PR errado.
> **Se o GitHub abrir o PR com a base `main`, TROQUE PARA `dev` ANTES DE CRIAR.**

1. Acesse o repositório no **GitHub**.
2. Clique na aba **Pull requests** → **New pull request**
   (ou use o botão **Compare & pull request** que aparece após o push).
3. **Confira a branch base.** Na tela do PR, o seletor **base:** (o primeiro, à esquerda da seta) deve estar em `dev`. Confira os dois campos:

   | Campo | Valor correto |
   |-------|---------------|
   | **base** | `dev` |
   | **compare** | sua branch (ex: `ACS-01`) |

   Visualmente, o topo da tela deve ficar assim:

   ```
   base: dev  <-  compare: ACS-01
   ```

   > [!WARNING]
   > Se aparecer `base: main`, **pare e altere para `dev`** antes de continuar.
   > Isso vale também quando você usa o botão **Compare & pull request**.

4. Escreva um **título** (pode ser o mesmo do commit) e uma **descrição** do que foi feito.
   - Se o PR tiver **migração de banco**, escreva isso na descrição.
   - Se mudar o **contrato** (`contracts/`), diga o que mudou e se app e painel já foram ajustados.
5. Clique em **Create pull request**.
6. **Aguarde a verificação automática.** No fim da página do PR aparecem três verificações: **App**, **Painel** e **Contrato**. Elas levam alguns minutos.
   - ✓ verde nas três: o PR pode seguir para revisão.
   - ✗ vermelho: clique em **Details** ao lado da que falhou para ver o erro, corrija na mesma branch e dê `git push`. A verificação roda de novo sozinha.
   - O GitHub não bloqueia o merge com ✗ (limite do plano grátis), mas **PR com ✗ não é mergeado**.
7. **Aguarde a revisão.** Não faça o merge por conta própria.

### Se o revisor pedir alterações

Não precisa criar outro PR. Faça os ajustes na **mesma branch** e envie de novo:

```bash
git add apps/web apps/mobile
git commit -m "ACS-01 [FRONT] Ajustes solicitados na revisão"
git push
```

O Pull Request se atualiza sozinho.

### Depois que o PR for aprovado e mergeado

Volte para a `dev` e atualize:

```bash
git checkout dev
git pull origin dev
```

---

## Usando o Claude Code

O projeto tem um **`CLAUDE.md`** na raiz com as regras que o Claude Code segue automaticamente.

- Rode o `claude` **sempre na raiz do repositório** (`ACS/`), mesmo quando estiver trabalhando só no app ou só no painel. Assim ele enxerga o planejamento, o contrato e as regras.
- Antes de pedir qualquer código, **crie a sua branch `ACS-XX`** (Passos 1 e 2 do fluxo). O Claude Code segue as mesmas regras de git que você.
- Para tarefas maiores, use o **plan mode** e aprove o plano antes da implementação.
- **Revise o diff** antes de commitar. O código é responsabilidade de quem abre o PR.
- Evite duas sessões editando o mesmo repositório ao mesmo tempo.

---

## Problemas comuns

<details>
<summary><b>Fiz commit na <code>main</code> sem querer!</b></summary>

**Não faça push!** Avise a equipe e peça ajuda antes de qualquer outra coisa.
Se ainda não deu push, dá para mover o commit para uma branch nova sem perder nada.

</details>

<details>
<summary><b>Commitei o <code>.env.local</code> ou o <code>env.json</code></b></summary>

**Não faça push** e avise a equipe. Se já tiver feito push, avise também: o responsável avalia se é preciso trocar as chaves.

</details>

<details>
<summary><b>Não sei em qual branch estou</b></summary>

```bash
git branch --show-current
```

</details>

<details>
<summary><b>Deu conflito ao atualizar a dev</b></summary>

Conflito significa que duas pessoas mexeram no mesmo trecho. Abra os arquivos marcados,
escolha como o código deve ficar, depois:

```bash
git add .
git commit
```

Se estiver em dúvida, chame alguém da equipe antes de continuar.

</details>

<details>
<summary><b>O push foi recusado</b></summary>

Provavelmente a branch remota tem algo que a sua não tem. Rode `git pull` na sua branch
e tente o push de novo. **Nunca use `git push --force`** sem alinhar com a equipe.

</details>

<details>
<summary><b>Pede usuário e senha no push</b></summary>

O GitHub não aceita mais senha. Use um **Personal Access Token**, o **GitHub CLI**
(`gh auth login`) ou uma **chave SSH**.

</details>

<details>
<summary><b>O painel abre em branco ou dá erro de conexão</b></summary>

- Confira se o arquivo `apps/web/.env.local` existe e tem os dois valores.
- Depois de mudar o `.env.local`, pare o `npm run dev` (`Ctrl + C`) e rode de novo.
- O projeto Supabase pode estar **pausado** (acontece após 7 dias sem uso). Avise o responsável para reativar.

</details>

<details>
<summary><b>O app não conecta ou não faz login</b></summary>

- Confira se o arquivo `apps/mobile/env.json` existe e tem os dois valores.
- Confira se o **Run** tem `--dart-define-from-file=env.json` em **Additional run args**.
- O projeto Supabase pode estar **pausado**. Avise o responsável.

</details>

<details>
<summary><b>O Android Studio não encontra o celular</b></summary>

- Ative as **Opções do desenvolvedor** e a **Depuração USB** no celular.
- Em alguns aparelhos (ex.: Xiaomi), também é preciso ativar **Instalar via USB** e **Depuração USB (configurações de segurança)**.
- Aceite o aviso **"Permitir depuração USB?"** que aparece no celular.
- Rode `flutter devices` para conferir.

</details>

---

## Cola rápida (cheat sheet)

```bash
# 1. Atualizar a dev
git checkout dev
git pull origin dev

# 2. Criar a branch da tarefa
git checkout -b ACS-01

# 3. Conferir (sem .env.local nem env.json!) e commitar, um commit por área
git status
git add apps/web apps/mobile
git commit -m "ACS-01 [FRONT] Criado tela de login"

# 4. Enviar a SUA branch (nunca a main!)
git push -u origin ACS-01

# 5. No GitHub: Pull requests → New pull request
#    base: dev <- compare: ACS-01
#    Depois, aguardar a revisão
```

```bash
# Painel web (na raiz do repositório)
cd apps/web && npm run dev

# App (dentro de apps/mobile)
flutter run --dart-define-from-file=env.json
flutter build apk --release --dart-define-from-file=env.json
```

---

<p align="center">
  Dúvidas? Pergunte para a equipe <b>antes</b> de fazer algo de que não tenha certeza.<br>
  <sub>Bom código!</sub>
</p>