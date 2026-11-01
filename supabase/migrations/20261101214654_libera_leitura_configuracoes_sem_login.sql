-- Libera a leitura de configuracoes sem login, usada pela tela "Esqueci a senha" do app.

drop policy "autenticado le configuracoes" on public.configuracoes;

create policy "todos leem configuracoes"
  on public.configuracoes for select
  to anon, authenticated
  using (true);

grant select on table public.configuracoes to anon;
