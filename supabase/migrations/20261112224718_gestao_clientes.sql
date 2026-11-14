-- Gestão de clientes: situação do cliente no app, edição do nome pelo operador e funções internas das Edge Functions.

create function public.meu_status()
returns table (
  nome              text,
  bloqueado         boolean,
  deve_trocar_senha boolean,
  senha_expirada    boolean,
  termo_pendente    boolean
)
language sql
stable
security definer
set search_path = ''
as $$
  select
    c.nome,
    not c.ativo,
    c.deve_trocar_senha,
    c.deve_trocar_senha and coalesce(c.senha_temp_expira_em < now(), false),
    c.termo_aceito_em is null
  from public.clientes c
  where c.id = (select auth.uid());
$$;

revoke execute on function public.meu_status() from public, anon;
grant execute on function public.meu_status() to authenticated, service_role;

create policy "operador edita clientes"
  on public.clientes for update
  to authenticated
  using ((select public.eh_operador()))
  with check ((select public.eh_operador()));

grant update (nome) on table public.clientes to authenticated;

create function public.encerrar_sessoes(usuario_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  delete from auth.sessions where user_id = usuario_id;
$$;

comment on function public.encerrar_sessoes(uuid) is 'Desconecta o usuário em todos os aparelhos. Só as Edge Functions chamam.';

create function public.senha_confere(usuario_id uuid, senha text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select u.encrypted_password = extensions.crypt(senha, u.encrypted_password)
       from auth.users u
      where u.id = usuario_id),
    false
  );
$$;

comment on function public.senha_confere(uuid, text) is 'Diz se a senha é a atual do usuário, sem fazer login. Só as Edge Functions chamam.';

revoke execute on function public.encerrar_sessoes(uuid), public.senha_confere(uuid, text) from public, anon, authenticated;
grant execute on function public.encerrar_sessoes(uuid), public.senha_confere(uuid, text) to service_role;
