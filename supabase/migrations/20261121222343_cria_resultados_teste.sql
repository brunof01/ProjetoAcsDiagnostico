-- Resultados dos testes do diagnóstico: o app grava cada teste na própria sessão em execução e o operador acompanha ao vivo.

create table public.resultados_teste (
  id            uuid primary key default gen_random_uuid(),
  sessao_id     uuid not null references public.sessoes_diagnostico (id) on delete cascade,
  tipo          text not null check (tipo in (
                  'aparelho', 'conexao', 'wifi_atual', 'wifi_vizinhas', 'latencia', 'dns', 'ip_publico', 'velocidade')),
  status        text not null check (status in ('ok', 'parcial', 'erro', 'nao_suportado')),
  schema_versao text not null check (schema_versao ~ '^[0-9]+\.[0-9]+$'),
  dados         jsonb check (dados is null or (jsonb_typeof(dados) = 'object' and pg_column_size(dados) <= 16384)),
  erro          jsonb check (erro is null or (jsonb_typeof(erro) = 'object' and pg_column_size(erro) <= 2048)),
  iniciado_em   timestamptz not null,
  concluido_em  timestamptz not null,
  recebido_em   timestamptz not null default now()
);

comment on column public.resultados_teste.id is 'Gerado pelo app, para que o reenvio de um mesmo resultado não grave duas linhas.';
comment on column public.resultados_teste.recebido_em is 'Hora do servidor ao receber o resultado; conta o prazo da sessão parada.';

create index resultados_teste_sessao_recebido_em on public.resultados_teste (sessao_id, recebido_em);

alter table public.resultados_teste enable row level security;

create function public.pode_enviar_resultado(sessao_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.cliente_pode_diagnosticar()
     and exists (
       select 1
         from public.sessoes_diagnostico s
        where s.id = pode_enviar_resultado.sessao_id
          and s.cliente_id = (select auth.uid())
          and s.status = 'em_execucao'
     );
$$;

revoke execute on function public.pode_enviar_resultado(uuid) from public, anon;
grant execute on function public.pode_enviar_resultado(uuid) to authenticated, service_role;

create policy "operador le resultados"
  on public.resultados_teste for select
  to authenticated
  using ((select public.eh_operador()));

create policy "cliente grava resultado da propria sessao em execucao"
  on public.resultados_teste for insert
  to authenticated
  with check (public.pode_enviar_resultado(sessao_id));

revoke all on table public.resultados_teste from anon, authenticated;
grant select on table public.resultados_teste to authenticated;
grant insert (id, sessao_id, tipo, status, schema_versao, dados, erro, iniciado_em, concluido_em)
  on table public.resultados_teste to authenticated;
grant all on table public.resultados_teste to service_role;

create or replace function public.expirar_sessoes()
returns void
language sql
set search_path = ''
as $$
  update public.sessoes_diagnostico s
     set status = case s.status when 'em_execucao' then 'interrompido' else 'expirado' end,
         finalizado_em = now()
   where (s.status = 'aguardando' and s.expira_em <= now())
      or (s.status = 'conectado' and s.conectado_em <= now() - interval '5 minutes')
      or (s.status = 'em_execucao'
          and greatest(
                s.iniciado_em,
                (select max(r.recebido_em) from public.resultados_teste r where r.sessao_id = s.id)
              ) <= now() - interval '3 minutes');
$$;

alter publication supabase_realtime add table public.resultados_teste;
