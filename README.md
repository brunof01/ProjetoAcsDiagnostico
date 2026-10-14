# ACS: Guia de Desenvolvimento Local

Bem-vindo(a) ao projeto **ACS**! Este guia explica, passo a passo, como configurar seu ambiente e como trabalhar no código **sem quebrar nada**. Leia com atenção antes de começar.

---

## Índice

1. [Regras de ouro](#regras-de-ouro)
2. [Estrutura de pastas](#estrutura-de-pastas)
3. [Configuração inicial (só uma vez)](#configuração-inicial-só-uma-vez)
4. [Ver a branch atual no terminal (Windows)](#ver-a-branch-atual-no-terminal-windows)
5. [Fluxo de trabalho diário](#fluxo-de-trabalho-diário)
6. [Padrão de commits](#padrão-de-commits)
7. [Pull Request e revisão](#pull-request-e-revisão)
8. [Problemas comuns](#problemas-comuns)
9. [Cola rápida (cheat sheet)](#cola-rápida-cheat-sheet)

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

---

## Estrutura de pastas

Todos os projetos ficam dentro de uma pasta **`ACS`**:

```
ACS/
├── acsmobile/   → projeto mobile
└── AcsWeb/      → projeto web
```

---

## Configuração inicial (só uma vez)

### 1. Configure seu nome e e-mail no Git

Isso identifica seus commits. Use o mesmo e-mail da sua conta do GitHub:

```bash
git config --global user.name "Seu Nome"
git config --global user.email "seu@email.com"
```

### 2. Crie as pastas

```bash
mkdir ACS
cd ACS
mkdir acsmobile AcsWeb
```

### 3. Clone cada projeto na sua respectiva pasta

> [!NOTE]
> Substitua `URL-DO-REPO-MOBILE` e `URL-DO-REPO-WEB` pelas URLs reais dos repositórios
> (botão verde **Code** no GitHub).

```bash
# Mobile
git clone URL-DO-REPO-MOBILE acsmobile

# Web
git clone URL-DO-REPO-WEB AcsWeb
```

### 4. Entre na branch `dev`

Ao clonar, você cai na `main`. **Troque para a `dev` imediatamente:**

```bash
cd acsmobile        # (ou cd AcsWeb)
git checkout dev
```

> [!TIP]
> Confira em qual branch você está a qualquer momento com `git branch --show-current`.

---

## Ver a branch atual no terminal (Windows)

Para evitar commits na branch errada, **configure seu terminal para mostrar o nome da branch o tempo todo**. Escolha **uma** das opções abaixo.

> [!TIP]
> Se estiver em dúvida, use a **Opção 1 ou 2 (Git Bash)**. Não exige nenhuma configuração.

### Opção 1: Git Bash Here (mais simples)

O Git Bash já vem instalado junto com o Git for Windows e mostra a branch automaticamente.

1. Abra a pasta do projeto no Explorador de Arquivos (ex: `ACS\acsmobile`).
2. Clique com o **botão direito** em um espaço vazio da pasta.
3. Escolha **Open Git Bash here**.
    - No Windows 11, pode ser necessário clicar antes em **Mostrar mais opções**.
4. A branch aparece entre parênteses, ao lado do caminho:

```
usuario@pc MINGW64 /c/ACS/acsmobile (dev)
$
```

### Opção 2: Git Bash dentro do VS Code

Assim você tem o terminal com a branch visível sem sair do editor.

1. No VS Code, pressione `Ctrl + Shift + P`.
2. Digite e selecione **Terminal: Select Default Profile**.
3. Escolha **Git Bash**.
4. Abra um terminal novo com `Ctrl + '` (ou menu **Terminal → New Terminal**).

Também é possível trocar na hora: no painel do terminal, clique na **setinha ao lado do `+`** e escolha **Git Bash**.

> [!NOTE]
> Se **Git Bash** não aparecer na lista, o Git for Windows não está instalado ou o VS Code foi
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
C:\ACS\acsmobile [dev ≡]>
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
C:\ACS\acsmobile [dev]>
```

### Sem configurar nada: comandos e atalhos

| Como | O que faz |
|------|-----------|
| `git branch --show-current` | Mostra só o nome da branch atual |
| `git status` | Mostra a branch e os arquivos alterados |
| Canto inferior esquerdo do VS Code | Exibe a branch atual o tempo todo |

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

### Passo 4: Faça o commit

```bash
git add .
git commit -m "ACS-01 [MOBILE] Criado tela de login"
```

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
> Ao criar o PR, a base vem como `main` por padrão. **Troque para `dev`.**

---

## Padrão de commits

### Formato

```
<ID-DO-CARTÃO> [<PROJETO>] <descrição do que foi feito>
```

### Tags de projeto

| Tag | Projeto   |
|-----|-----------|
| `[MOBILE]` | acsmobile |
| `[WEB]` | AcsWeb    |

### Exemplos

**Certo**

```
ACS-01 [MOBILE] Criado tela de login
ACS-07 [WEB] Corrigido erro no cadastro de usuário
ACS-12 [MOBILE] Ajustado layout da tela inicial
```

**Errado**

```
arrumei umas coisas
tela de login
ACS-01 criado tela      ← faltou a tag [MOBILE] ou [WEB]
```

> [!TIP]
> Descreva **o que foi feito**, de forma curta e clara. Quem ler o histórico daqui a seis meses agradece.

---

## Pull Request e revisão

> [!CAUTION]
> **O GitHub vem com a branch `base` como `main` por padrão. TROQUE PARA `dev` ANTES DE CRIAR O PR.**
> Todo Pull Request de tarefa deve ter **base: `dev`**. Um PR apontando para a `main` é um PR errado.

1. Acesse o repositório no **GitHub**.
2. Clique na aba **Pull requests** → **New pull request**
   (ou use o botão **Compare & pull request** que aparece após o push).
3. **Troque a branch base de `main` para `dev`.** Na tela do PR, clique no seletor **base:** (o primeiro, à esquerda da seta) e escolha `dev`. Depois confira os dois campos:

   | Campo | Valor correto | Valor padrão do GitHub (errado) |
      |-------|---------------|----------------------------------|
   | **base** | `dev` | `main` |
   | **compare** | sua branch (ex: `ACS-01`) | |

   Visualmente, o topo da tela deve ficar assim:

   ```
   base: dev  <-  compare: ACS-01
   ```

   > [!WARNING]
   > Se aparecer `base: main`, **pare e altere para `dev`** antes de continuar.
   > Isso vale também quando você usa o botão **Compare & pull request**: ele costuma abrir com `main`.

4. Escreva um **título** (pode ser o mesmo do commit) e uma **descrição** do que foi feito.
5. Clique em **Create pull request**.
6. **Aguarde a revisão.** Não faça o merge por conta própria.

### Se o revisor pedir alterações

Não precisa criar outro PR. Faça os ajustes na **mesma branch** e envie de novo:

```bash
git add .
git commit -m "ACS-01 [MOBILE] Ajustes solicitados na revisão"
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

## Problemas comuns

<details>
<summary><b>Fiz commit na <code>main</code> sem querer!</b></summary>

**Não faça push!** Avise a equipe e peça ajuda antes de qualquer outra coisa.
Se ainda não deu push, dá para mover o commit para uma branch nova sem perder nada.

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

---

## Cola rápida (cheat sheet)

```bash
# 1. Atualizar a dev
git checkout dev
git pull origin dev

# 2. Criar a branch da tarefa
git checkout -b ACS-01

# 3. Commitar
git add .
git commit -m "ACS-01 [MOBILE] Criado tela de login"

# 4. Enviar a SUA branch (nunca a main!)
git push -u origin ACS-01

# 5. No GitHub: Pull requests → New pull request
#    ATENÇÃO: trocar a base de main para dev (base: dev <- compare: ACS-01)
#    Depois, aguardar a revisão
```

---

<p align="center">
  Dúvidas? Pergunte para a equipe <b>antes</b> de fazer algo de que não tenha certeza.<br>
  <sub>Bom código!</sub>
</p>