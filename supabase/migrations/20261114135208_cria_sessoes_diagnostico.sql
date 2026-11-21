-- Sessões de diagnóstico: código de 6 dígitos gerado pelo operador e resgatado pelo cliente, com expiração automática e Realtime.

create extension if not exists pg_cron with schema pg_catalog;
grant usage on schema cron to postgres;
grant all privileges on all tables in schema cron to postgres;

create table public.sessoes_diagnostico (
  id                 uuid primary key default gen_random_uuid(),
  cliente_id         uuid not null references public.clientes (id) on delete cascade,
  operador_id        uuid references public.operadores (id) on delete set null,
  codigo             char(6) not null check (codigo ~ '^[0-9]{6}$'),
  status             text not null default 'aguardando' check (status in (
                       'aguardando', 'conectado', 'em_execucao', 'concluido',
                       'expirado', 'cancelado', 'invalidado', 'interrompido')),
  tentativas_erradas smallint not null default 0,
  aparelho           jsonb,
  criado_em          timestamptz not null default now(),
  expira_em          timestamptz not null,
  conectado_em       timestamptz,
  iniciado_em        timestamptz,
  finalizado_em      timestamptz
);

comment on column public.sessoes_diagnostico.aparelho is 'Resumo do celular enviado ao resgatar o código: fabricante, modelo, sistema e versao_sistema.';

create unique index sessoes_diagnostico_uma_ativa_por_cliente
  on public.sessoes_diagnostico (cliente_id)
  where status in ('aguardando', 'conectado', 'em_execucao');

create index sessoes_diagnostico_cliente_criado_em
  on public.sessoes_diagnostico (cliente_id, criado_em desc);

alter table public.sessoes_diagnostico enable row level security;

create policy "operador le sessoes"
  on public.sessoes_diagnostico for select
  to authenticated
  using ((select public.eh_operador()));

revoke all on table public.sessoes_diagnostico from anon, authenticated;
grant select on table public.sessoes_diagnostico to authenticated;
grant all on table public.sessoes_diagnostico to service_role;

create function public.cliente_pode_diagnosticar()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
      from public.clientes c
     where c.id = (select auth.uid())
       and c.ativo
       and not c.deve_trocar_senha
  );
$$;

create function public.gerar_codigo(cliente_id uuid)
returns table (sessao_id uuid, codigo text, expira_em timestamptz)
language plpgsql
security definer
set search_path = ''
as $$
#variable_conflict use_column
declare
  cliente_ativo boolean;
  nova public.sessoes_diagnostico;
begin
  if not public.eh_operador() then
    raise exception 'sem_permissao' using errcode = '42501';
  end if;

  select c.ativo into cliente_ativo
    from public.clientes c
   where c.id = gerar_codigo.cliente_id
   for update;
  if not found then
    raise exception 'cliente_nao_encontrado';
  end if;
  if not cliente_ativo then
    raise exception 'cliente_bloqueado';
  end if;

  update public.sessoes_diagnostico s
     set status = 'cancelado', finalizado_em = now()
   where s.cliente_id = gerar_codigo.cliente_id
     and s.status in ('aguardando', 'conectado', 'em_execucao');

  insert into public.sessoes_diagnostico (cliente_id, operador_id, codigo, expira_em)
  values (
    gerar_codigo.cliente_id,
    (select auth.uid()),
    lpad(((('x' || encode(extensions.gen_random_bytes(8), 'hex'))::bit(64)::bigint & 9223372036854775807) % 1000000)::text, 6, '0'),
    now() + interval '10 minutes'
  )
  returning * into nova;

  return query select nova.id, nova.codigo::text, nova.expira_em;
end;
$$;

create function public.cancelar_sessao(sessao_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
#variable_conflict use_column
begin
  if not public.eh_operador() then
    raise exception 'sem_permissao' using errcode = '42501';
  end if;

  update public.sessoes_diagnostico s
     set status = 'cancelado', finalizado_em = now()
   where s.id = cancelar_sessao.sessao_id
     and s.status in ('aguardando', 'conectado', 'em_execucao');
  return found;
end;
$$;

create function public.resgatar_codigo(codigo text, aparelho jsonb default null)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
#variable_conflict use_column
declare
  sessao public.sessoes_diagnostico;
begin
  if not public.cliente_pode_diagnosticar() then
    return null;
  end if;

  select * into sessao
    from public.sessoes_diagnostico s
   where s.cliente_id = (select auth.uid())
     and s.status = 'aguardando'
   for update;
  if not found then
    return null;
  end if;

  if sessao.expira_em <= now() then
    update public.sessoes_diagnostico s
       set status = 'expirado', finalizado_em = now()
     where s.id = sessao.id;
    return null;
  end if;

  if sessao.codigo <> coalesce(trim(resgatar_codigo.codigo), '') then
    update public.sessoes_diagnostico s
       set tentativas_erradas = s.tentativas_erradas + 1,
           status = case when s.tentativas_erradas + 1 >= 5 then 'invalidado' else s.status end,
           finalizado_em = case when s.tentativas_erradas + 1 >= 5 then now() else s.finalizado_em end
     where s.id = sessao.id;
    return null;
  end if;

  update public.sessoes_diagnostico s
     set status = 'conectado',
         conectado_em = now(),
         aparelho = jsonb_strip_nulls(jsonb_build_object(
           'fabricante', left(resgatar_codigo.aparelho ->> 'fabricante', 60),
           'modelo', left(resgatar_codigo.aparelho ->> 'modelo', 60),
           'sistema', left(resgatar_codigo.aparelho ->> 'sistema', 20),
           'versao_sistema', left(resgatar_codigo.aparelho ->> 'versao_sistema', 20)))
   where s.id = sessao.id;

  return jsonb_build_object(
    'sessao_id', sessao.id,
    'testes', jsonb_build_array('aparelho', 'conexao', 'wifi_atual', 'wifi_vizinhas', 'latencia', 'dns', 'ip_publico', 'velocidade')
  );
end;
$$;

create function public.iniciar_diagnostico(sessao_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
#variable_conflict use_column
begin
  if not public.cliente_pode_diagnosticar() then
    return false;
  end if;

  update public.sessoes_diagnostico s
     set status = 'em_execucao', iniciado_em = now()
   where s.id = iniciar_diagnostico.sessao_id
     and s.cliente_id = (select auth.uid())
     and s.status = 'conectado'
     and s.conectado_em > now() - interval '5 minutes';
  return found;
end;
$$;

create function public.finalizar_diagnostico(sessao_id uuid)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
#variable_conflict use_column
begin
  if not public.cliente_pode_diagnosticar() then
    return false;
  end if;

  update public.sessoes_diagnostico s
     set status = 'concluido', finalizado_em = now()
   where s.id = finalizar_diagnostico.sessao_id
     and s.cliente_id = (select auth.uid())
     and s.status = 'em_execucao';
  return found;
end;
$$;

create function public.expirar_sessoes()
returns void
language sql
set search_path = ''
as $$
  update public.sessoes_diagnostico s
     set status = case s.status when 'em_execucao' then 'interrompido' else 'expirado' end,
         finalizado_em = now()
   where (s.status = 'aguardando' and s.expira_em <= now())
      or (s.status = 'conectado' and s.conectado_em <= now() - interval '5 minutes')
      or (s.status = 'em_execucao' and s.iniciado_em <= now() - interval '3 minutes');
$$;

comment on function public.expirar_sessoes() is 'Encerra sessões abandonadas. Executada a cada minuto pelo pg_cron.';

select cron.schedule('expirar-sessoes-diagnostico', '* * * * *', 'select public.expirar_sessoes()');

revoke execute on function
  public.gerar_codigo(uuid), public.cancelar_sessao(uuid), public.resgatar_codigo(text, jsonb),
  public.iniciar_diagnostico(uuid), public.finalizar_diagnostico(uuid)
  from public, anon;
grant execute on function
  public.gerar_codigo(uuid), public.cancelar_sessao(uuid), public.resgatar_codigo(text, jsonb),
  public.iniciar_diagnostico(uuid), public.finalizar_diagnostico(uuid)
  to authenticated, service_role;

revoke execute on function public.cliente_pode_diagnosticar(), public.expirar_sessoes() from public, anon, authenticated;

alter publication supabase_realtime add table public.sessoes_diagnostico, public.clientes;
