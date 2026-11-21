// Clientes no painel: leitura, busca, ações do operador, atualização ao vivo e a situação exibida no selo da lista e da ficha.

import { apenasDigitos } from './cpf'
import { chamarFuncao } from './funcoes'
import { supabase } from './supabase'
import { useTempoReal } from './useTempoReal'

export type Cliente = {
  id: string
  cpf: string
  nome: string
  ativo: boolean
  deve_trocar_senha: boolean
  senha_temp_expira_em: string | null
}

const COLUNAS_CLIENTE = 'id, cpf, nome, ativo, deve_trocar_senha, senha_temp_expira_em'

export const LIMITE_LISTA = 100

export async function buscarClientes(termo: string): Promise<Cliente[]> {
  let consulta = supabase.from('clientes').select(COLUNAS_CLIENTE).order('nome').limit(LIMITE_LISTA)
  const texto = termo.trim()
  if (texto) {
    consulta = /^[\d.\-\s]+$/.test(texto)
      ? consulta.like('cpf', `%${apenasDigitos(texto)}%`)
      : consulta.ilike('nome', `%${texto}%`)
  }
  const { data, error } = await consulta
  if (error) throw new Error('Não foi possível carregar os clientes. Tente recarregar a página.')
  return data as Cliente[]
}

export async function buscarCliente(id: string): Promise<Cliente | null> {
  const { data, error } = await supabase.from('clientes').select(COLUNAS_CLIENTE).eq('id', id).maybeSingle()
  if (error) throw new Error('Não foi possível carregar o cliente.')
  return data as Cliente | null
}

export async function cadastrarCliente(cpf: string, nome: string): Promise<string> {
  const resposta = await chamarFuncao<{ senha_temporaria: string }>('criar-cliente', { cpf: apenasDigitos(cpf), nome })
  return resposta.senha_temporaria
}

export async function alterarNome(id: string, nome: string): Promise<void> {
  const { error } = await supabase.from('clientes').update({ nome }).eq('id', id).select('id').single()
  if (error) throw new Error('Não foi possível salvar o nome. Tente de novo em instantes.')
}

export async function resetarSenha(id: string): Promise<string> {
  const resposta = await chamarFuncao<{ senha_temporaria: string }>('resetar-senha', { cliente_id: id })
  return resposta.senha_temporaria
}

export async function definirBloqueio(id: string, bloquear: boolean): Promise<void> {
  await chamarFuncao('bloquear-cliente', { cliente_id: id, bloquear })
}

export async function excluirCliente(id: string): Promise<void> {
  await chamarFuncao('excluir-cliente', { cliente_id: id })
}

export function useClientesAoVivo(aoMudar: () => void) {
  useTempoReal('clientes', undefined, aoMudar)
}

export function useClienteAoVivo(id: string, aoMudar: () => void) {
  useTempoReal('clientes', `id=eq.${id}`, aoMudar)
}

export function situacaoDe(cliente: Cliente): { cor: string; texto: string } {
  if (!cliente.ativo) return { cor: 'red', texto: 'Bloqueado' }
  if (cliente.deve_trocar_senha) {
    const expirada = cliente.senha_temp_expira_em !== null && new Date(cliente.senha_temp_expira_em) < new Date()
    return expirada
      ? { cor: 'orange', texto: 'Senha temporária expirada' }
      : { cor: 'yellow', texto: 'Aguardando troca de senha' }
  }
  return { cor: 'teal', texto: 'Ativo' }
}
