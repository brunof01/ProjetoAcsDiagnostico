-- Estrutura inicial: tabelas operadores, clientes e configuracoes, com RLS e GRANTs explícitos.

create function public.eh_operador()
returns boolean
language sql
stable
set search_path = ''
as $$
  select coalesce((auth.jwt() -> 'app_metadata' ->> 'papel') = 'operador', false);
$$;

revoke execute on function public.eh_operador() from public, anon;
grant execute on function public.eh_operador() to authenticated, service_role;

create table public.operadores (
  id        uuid primary key references auth.users (id) on delete cascade,
  nome      text not null check (length(trim(nome)) > 0),
  criado_em timestamptz not null default now()
);

create table public.clientes (
  id                   uuid primary key references auth.users (id) on delete cascade,
  cpf                  char(11) not null unique check (cpf ~ '^[0-9]{11}$'),
  nome                 text not null check (length(trim(nome)) > 0),
  ativo                boolean not null default true,
  deve_trocar_senha    boolean not null default true,
  senha_temp_expira_em timestamptz,
  termo_aceito_em      timestamptz,
  criado_por           uuid references public.operadores (id) on delete set null,
  criado_em            timestamptz not null default now()
);

create table public.configuracoes (
  id               smallint primary key default 1 check (id = 1),
  nome_provedor    text not null,
  telefone_suporte text
);

comment on table public.configuracoes is 'Dados do provedor exibidos no app. Sempre uma única linha (id = 1).';

insert into public.configuracoes (id, nome_provedor, telefone_suporte)
values (1, 'Provedor de internet', null);

alter table public.operadores    enable row level security;
alter table public.clientes      enable row level security;
alter table public.configuracoes enable row level security;

create policy "operador le operadores"
  on public.operadores for select
  to authenticated
  using ((select public.eh_operador()));

create policy "operador le clientes"
  on public.clientes for select
  to authenticated
  using ((select public.eh_operador()));

create policy "autenticado le configuracoes"
  on public.configuracoes for select
  to authenticated
  using (true);

revoke all on table public.operadores, public.clientes, public.configuracoes from anon, authenticated;
grant select on table public.operadores, public.clientes, public.configuracoes to authenticated;
grant all on table public.operadores, public.clientes, public.configuracoes to service_role;
