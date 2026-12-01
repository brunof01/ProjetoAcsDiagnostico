-- Traceroute entra no diagnóstico: a tabela aceita o tipo novo e o resgate do código o inclui na lista de testes, depois da latência.

alter table public.resultados_teste drop constraint resultados_teste_tipo_check;

alter table public.resultados_teste add constraint resultados_teste_tipo_check check (tipo in (
  'aparelho', 'conexao', 'wifi_atual', 'wifi_vizinhas', 'latencia', 'traceroute', 'dns', 'ip_publico', 'velocidade'));

create or replace function public.resgatar_codigo(codigo text, aparelho jsonb default null)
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
     and s.status in ('aguardando', 'conectado')
   for update;
  if not found then
    return null;
  end if;

  if (sessao.status = 'aguardando' and sessao.expira_em <= now())
     or (sessao.status = 'conectado' and sessao.conectado_em <= now() - interval '5 minutes') then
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
         conectado_em = coalesce(s.conectado_em, now()),
         aparelho = jsonb_strip_nulls(jsonb_build_object(
           'fabricante', left(resgatar_codigo.aparelho ->> 'fabricante', 60),
           'modelo', left(resgatar_codigo.aparelho ->> 'modelo', 60),
           'sistema', left(resgatar_codigo.aparelho ->> 'sistema', 20),
           'versao_sistema', left(resgatar_codigo.aparelho ->> 'versao_sistema', 20)))
   where s.id = sessao.id;

  return jsonb_build_object(
    'sessao_id', sessao.id,
    'testes', jsonb_build_array(
      'aparelho', 'conexao', 'wifi_atual', 'wifi_vizinhas', 'latencia', 'traceroute', 'dns', 'ip_publico', 'velocidade')
  );
end;
$$;
