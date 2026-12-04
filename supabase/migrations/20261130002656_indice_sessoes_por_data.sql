-- Tela inicial do painel: busca os diagnósticos criados a partir de hoje a cada mudança ao vivo, então as sessões ganham um índice pela data de criação.

create index sessoes_diagnostico_criado_em on public.sessoes_diagnostico (criado_em);
