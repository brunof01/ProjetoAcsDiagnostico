// Diagnósticos como o painel lê do banco: a sessão com o cliente, os resultados de cada teste e as listas da página Diagnósticos e do histórico da ficha, com atualização ao vivo.

import { limitesDoPeriodo, type Periodo } from './periodo'
import { ATIVAS, type Aparelho, type StatusSessao } from './sessoes'
import { supabase } from './supabase'
import { useTempoReal } from './useTempoReal'

export type TipoTeste =
  | 'aparelho'
  | 'conexao'
  | 'wifi_atual'
  | 'wifi_vizinhas'
  | 'latencia'
  | 'traceroute'
  | 'dns'
  | 'ip_publico'
  | 'velocidade'

export type StatusResultado = 'ok' | 'parcial' | 'erro' | 'nao_suportado'

export type Resultado = {
  id: string
  tipo: TipoTeste
  status: StatusResultado
  dados: Record<string, unknown> | null
  erro: { codigo: string; mensagem?: string } | null
  iniciado_em: string
  concluido_em: string
}

// Campos de cada tipo; qualquer um pode faltar.
export type DadosAparelho = Aparelho & { sdk_int?: number; versao_app?: string }
export type DadosConexao = { tipo_conexao?: 'wifi' | 'movel' | 'ethernet' | 'nenhuma' | 'outra'; vpn_ativa?: boolean }
export type Faixa = '2.4' | '5' | '6'
export type DadosWifiAtual = {
  ip_local?: string
  gateway?: string
  permissao_localizacao?: 'concedida' | 'negada' | 'nao_solicitada'
  ssid?: string
  bssid?: string
  rssi_dbm?: number
  frequencia_mhz?: number
  faixa?: Faixa
  canal?: number
  link_mbps?: number
  suporta_5ghz?: boolean
}
export type RedeVizinha = { canal: number; faixa: Faixa; rssi_dbm?: number }
export type DadosWifiVizinhas = { redes?: RedeVizinha[] }
export type DadosLatencia = {
  alvo?: 'gateway' | 'internet'
  host?: string
  metodo?: string
  enviados?: number
  recebidos?: number
  perda_pct?: number
  rtt_ms?: { min?: number; media?: number; max?: number; jitter?: number }
}
export type Salto = { salto: number; ip?: string; rtt_ms?: number }
export type DadosTraceroute = { destino?: string; chegou?: boolean; saltos?: Salto[] }
export type DadosDns = { consultas?: { dominio: string; sucesso: boolean; tempo_ms?: number }[]; tempo_medio_ms?: number }
export type DadosIpPublico = { ip?: string; versao_ip?: 4 | 6; fonte?: string; colo?: string; pais?: string }
export type DadosVelocidade = {
  servidor?: string
  download_mbps?: number
  upload_mbps?: number
  latencia_ms?: number
  jitter_ms?: number
  bytes_baixados?: number
  bytes_enviados?: number
  conexoes_paralelas?: number
  rede_movel_confirmada?: boolean
}

export type Diagnostico = {
  id: string
  status: StatusSessao
  aparelho: Aparelho | null
  criado_em: string
  iniciado_em: string | null
  finalizado_em: string | null
  cliente: { id: string; nome: string } | null
}

export type ItemHistorico = { id: string; status: StatusSessao; criado_em: string; velocidade: DadosVelocidade | null }

export type ItemDiagnostico = Pick<Diagnostico, 'id' | 'status' | 'criado_em' | 'iniciado_em' | 'cliente'> & {
  velocidade: DadosVelocidade | null
}

export const LIMITE_HISTORICO = 30

export const LIMITE_LISTA = 200

export async function buscarDiagnostico(id: string): Promise<Diagnostico | null> {
  const { data, error } = await supabase
    .from('sessoes_diagnostico')
    .select('id, status, aparelho, criado_em, iniciado_em, finalizado_em, cliente:clientes(id, nome)')
    .eq('id', id)
    .maybeSingle()
  if (error) throw new Error('Não foi possível carregar o diagnóstico.')
  return data as Diagnostico | null
}

export async function buscarResultados(sessaoId: string): Promise<Resultado[]> {
  const { data, error } = await supabase
    .from('resultados_teste')
    .select('id, tipo, status, dados, erro, iniciado_em, concluido_em')
    .eq('sessao_id', sessaoId)
    .order('iniciado_em')
  if (error) throw new Error('Não foi possível carregar os resultados dos testes.')
  return data as Resultado[]
}

export async function buscarHistorico(clienteId: string): Promise<ItemHistorico[]> {
  const { data, error } = await supabase
    .from('sessoes_diagnostico')
    .select('id, status, criado_em, resultados_teste(dados)')
    .eq('cliente_id', clienteId)
    .not('iniciado_em', 'is', null)
    .eq('resultados_teste.tipo', 'velocidade')
    .order('criado_em', { ascending: false })
    .limit(LIMITE_HISTORICO)
  if (error) throw new Error('Não foi possível carregar o histórico de diagnósticos.')
  type Linha = Omit<ItemHistorico, 'velocidade'> & { resultados_teste: { dados: DadosVelocidade | null }[] }
  return (data as Linha[]).map(({ resultados_teste, ...sessao }) => ({
    ...sessao,
    velocidade: resultados_teste[0]?.dados ?? null,
  }))
}

/** Os em andamento, de qualquer data, e os que começaram dentro do período, mais novos primeiro e com a velocidade medida; com clienteId, só os desse cliente. */
export async function buscarDiagnosticos(periodo: Periodo, clienteId: string | null): Promise<ItemDiagnostico[]> {
  const { inicio, fim } = limitesDoPeriodo(periodo)
  const doPeriodo = [
    inicio && `criado_em.gte.${inicio.toISOString()}`,
    fim && `criado_em.lt.${fim.toISOString()}`,
    'iniciado_em.not.is.null',
  ].filter(Boolean)
  let consulta = supabase
    .from('sessoes_diagnostico')
    .select('id, status, criado_em, iniciado_em, cliente:clientes(id, nome), resultados_teste(dados)')
    .or(`status.in.(${ATIVAS.join(',')}),and(${doPeriodo.join(',')})`)
    .eq('resultados_teste.tipo', 'velocidade')
  if (clienteId) consulta = consulta.eq('cliente_id', clienteId)
  const { data, error } = await consulta.order('criado_em', { ascending: false }).limit(LIMITE_LISTA)
  if (error) throw new Error('Não foi possível carregar os diagnósticos.')
  type Linha = Omit<ItemDiagnostico, 'velocidade'> & { resultados_teste: { dados: DadosVelocidade | null }[] }
  return (data as unknown as Linha[]).map(({ resultados_teste, ...sessao }) => ({
    ...sessao,
    velocidade: resultados_teste[0]?.dados ?? null,
  }))
}

export function useDiagnosticoAoVivo(id: string, aoMudar: () => void) {
  useTempoReal('sessoes_diagnostico', `id=eq.${id}`, aoMudar)
  useTempoReal('resultados_teste', `sessao_id=eq.${id}`, aoMudar)
}

export function useDiagnosticosAoVivo(aoMudar: () => void) {
  useTempoReal('sessoes_diagnostico', undefined, aoMudar)
}
