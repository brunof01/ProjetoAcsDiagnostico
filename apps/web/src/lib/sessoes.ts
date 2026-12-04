// Sessão de diagnóstico como o painel lê do banco, textos dos status e chamadas para gerar, cancelar e acompanhar ao vivo o código.

import { supabase } from './supabase'
import { useTempoReal } from './useTempoReal'

export type StatusSessao =
  | 'aguardando'
  | 'conectado'
  | 'em_execucao'
  | 'concluido'
  | 'expirado'
  | 'cancelado'
  | 'invalidado'
  | 'interrompido'

export type Aparelho = { fabricante?: string; modelo?: string; sistema?: string; versao_sistema?: string }

export type Sessao = {
  id: string
  codigo: string
  status: StatusSessao
  aparelho: Aparelho | null
  expira_em: string
  conectado_em: string | null
}

const COLUNAS_SESSAO = 'id, codigo, status, aparelho, expira_em, conectado_em'

export const ATIVAS: StatusSessao[] = ['aguardando', 'conectado', 'em_execucao']

const PRAZO_PARA_INICIAR_MS = 5 * 60 * 1000

export function prazoDoCodigo(sessao: Sessao): string {
  if (sessao.status === 'conectado' && sessao.conectado_em) {
    return new Date(new Date(sessao.conectado_em).getTime() + PRAZO_PARA_INICIAR_MS).toISOString()
  }
  return sessao.expira_em
}

export const STATUS: Record<StatusSessao, { texto: string; curto: string; cor: string }> = {
  aguardando: { texto: 'Aguardando o cliente digitar o código', curto: 'Aguardando o cliente', cor: 'blue' },
  conectado: { texto: 'Cliente conectado, aguardando ele tocar em Iniciar', curto: 'Cliente conectado', cor: 'teal' },
  em_execucao: { texto: 'Diagnóstico em execução', curto: 'Em execução', cor: 'teal' },
  concluido: { texto: 'Diagnóstico concluído', curto: 'Concluído', cor: 'green' },
  expirado: { texto: 'Código expirado', curto: 'Expirado', cor: 'gray' },
  cancelado: { texto: 'Código cancelado', curto: 'Cancelado', cor: 'gray' },
  invalidado: { texto: 'Código invalidado após 5 tentativas erradas', curto: 'Invalidado', cor: 'red' },
  interrompido: { texto: 'Diagnóstico interrompido: o app parou de responder', curto: 'Interrompido', cor: 'orange' },
}

const ERROS_GERAR: Record<string, string> = {
  cliente_bloqueado: 'Desbloqueie o cliente antes de gerar um código.',
  cliente_nao_encontrado: 'Cliente não encontrado. Ele pode ter sido excluído.',
}

export async function buscarUltimaSessao(clienteId: string): Promise<Sessao | null> {
  const { data, error } = await supabase
    .from('sessoes_diagnostico')
    .select(COLUNAS_SESSAO)
    .eq('cliente_id', clienteId)
    .order('criado_em', { ascending: false })
    .limit(1)
    .maybeSingle()
  if (error) throw new Error('Não foi possível carregar o código de diagnóstico.')
  return data as Sessao | null
}

export async function gerarCodigo(clienteId: string): Promise<void> {
  const { error } = await supabase.rpc('gerar_codigo', { cliente_id: clienteId })
  if (error) throw new Error(ERROS_GERAR[error.message] ?? 'Não foi possível gerar o código. Tente de novo em instantes.')
}

export async function cancelarSessao(sessaoId: string): Promise<void> {
  const { error } = await supabase.rpc('cancelar_sessao', { sessao_id: sessaoId })
  if (error) throw new Error('Não foi possível cancelar o código. Tente de novo em instantes.')
}

export function useSessoesAoVivo(clienteId: string, aoMudar: () => void) {
  useTempoReal('sessoes_diagnostico', `cliente_id=eq.${clienteId}`, aoMudar)
}

export function descreverAparelho(aparelho: Aparelho): string {
  const sistema = aparelho.sistema === 'android' ? 'Android' : aparelho.sistema === 'ios' ? 'iOS' : aparelho.sistema
  const nome = [aparelho.fabricante, aparelho.modelo].filter(Boolean).join(' ')
  const versao = [sistema, aparelho.versao_sistema].filter(Boolean).join(' ')
  return [nome, versao].filter(Boolean).join(', ') || 'Aparelho não informado'
}
