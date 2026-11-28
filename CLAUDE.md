# ACS: Diagnóstico de Conectividade

Sistema para o suporte técnico de um provedor de internet diagnosticar a rede do cliente (trecho roteador → celular):

- **App Android (Flutter):** o cliente entra com CPF e senha, faz um teste rápido de velocidade ou um diagnóstico com código de 6 dígitos que envia os resultados ao suporte.
- **Painel web (React + Vite + TypeScript):** o operador cadastra clientes, gera o código e acompanha os resultados ao vivo.
- **Supabase:** banco, login, RLS, Realtime e Edge Functions. Não há servidor próprio.

**`docs/PLANEJAMENTO.md` é a fonte da verdade** (decisões D1 a D47, arquitetura, banco, roadmap). Se algo aqui ou no código conflitar com ele, o planejamento vale; em caso de dúvida, pergunte antes de implementar.

## Estrutura

```text
apps/mobile/     App Flutter (Android; ios/ mantido sem uso)
apps/web/        Painel React + Vite + TypeScript
supabase/        migrations/, functions/, seed.sql, config.toml
contracts/       JSON Schema dos resultados de teste + exemplos
docs/            PLANEJAMENTO.md, CONVENCOES.md, COMANDOS.md
.github/         workflows/verificacao.yml (analyze, testes, lint, build e contrato em todo PR para a dev)
```

| Parte | IDE |
|---|---|
| `apps/mobile` | Android Studio, abrindo só essa pasta |
| Todo o resto | VS Code, aberto na raiz |

O Claude Code roda sempre na raiz do repositório.

## Comandos principais

Lista completa e quando usar cada um: `docs/COMANDOS.md`.

```bash
# App (em apps/mobile)
flutter analyze && flutter test
flutter run --dart-define-from-file=env.json
flutter build apk --release --dart-define-from-file=env.json

# Painel (em apps/web)
npm run dev
npm run lint && npm run build

# Contrato (em contracts)
npm run validar

# Banco (na raiz)
npx supabase migration new <nome>
npx supabase db push --remote --dry-run
```

## Git e commits

- **Nunca commitar nem dar push na `main` ou na `dev`.** Confira com `git branch --show-current` antes de qualquer commit.
- Todo trabalho acontece numa branch `ACS-XX` (ID do cartão), criada a partir da `dev` atualizada.
- Push só da própria branch; Pull Request sempre com base `dev`. O PR roda a verificação automática e só é mergeado com ✓ em App, Painel e Contrato.
- Até 3 commits por tarefa, um por área, no formato `ACS-XX [ÁREA] descrição`:
  `[BACK]` supabase/functions/, supabase/config.toml · `[FRONT]` apps/web, apps/mobile · `[DB]` supabase/migrations/, supabase/seed.sql, contracts/
- A documentação vai no commit da área que ela descreve; doc que não é de nenhuma área (regras de equipe, visão geral) vai no commit da área principal da tarefa.
- Nunca usar `git push --force` nem reescrever histórico compartilhado.

## Regras fixas

1. **Nunca usar a secret key do Supabase** em nenhum arquivo, commit ou mensagem. Só a URL e a publishable key, e só em `apps/web/.env.local` e `apps/mobile/env.json`, que ficam fora do git.
2. **Mudanças no banco só por migração** em `supabase/migrations/` (`npx supabase migration new`). Nunca alterar tabelas, RLS ou funções direto no painel do Supabase, e nunca editar uma migração já aplicada ou mergeada: confira com `npx supabase migration list --remote` e, se já rodou, crie uma migração nova com a correção (`docs/COMANDOS.md`, seção 2.4).
3. **Toda tabela nova tem RLS ligado, policies e GRANT explícito** para `authenticated` e `service_role` (o projeto não expõe tabelas novas automaticamente). Modelo: `supabase/migrations/*_estrutura_inicial.sql`.
4. **Seguir o contrato em `contracts/`** para todo resultado de teste. Mudou o contrato: atualize schemas e exemplos e rode `npm run validar`. Regras em `docs/CONVENCOES.md`, seção 1.
5. **Código específico do Android fica atrás de interfaces:** dados nativos de Wi-Fi via `WifiDetalhesService` (`apps/mobile/lib/platform/`), verificação de sistema só em `apps/mobile/lib/core/plataforma.dart`. Todo teste aceita `nao_suportado`.
6. **Comentários mínimos:** só uma linha identificando o arquivo e explicações de nomes pouco claros. Detalhes em `docs/CONVENCOES.md`, seção 2.
7. **Chamadas ao Supabase só em `apps/web/src/lib/` e `apps/mobile/lib/core/`:** telas e componentes usam as funções dessas pastas e não importam o Supabase nem citam tabelas, RPCs ou Edge Functions. Detalhes em `docs/CONVENCOES.md`, seção 3.
