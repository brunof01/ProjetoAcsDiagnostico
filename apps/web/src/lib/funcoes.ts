// Chamada das Edge Functions, com os códigos de erro traduzidos em mensagens para o operador.

import { FunctionsHttpError } from '@supabase/supabase-js'
import { supabase } from './supabase'

const MENSAGENS: Record<string, string> = {
  cpf_invalido: 'CPF inválido. Confira os números digitados.',
  nome_invalido: 'Informe o nome do cliente, com até 120 caracteres.',
  cpf_ja_cadastrado: 'Já existe um cliente com esse CPF.',
  cliente_nao_encontrado: 'Cliente não encontrado. Ele pode ter sido excluído.',
  sem_permissao: 'Sua conta não tem permissão para esta ação.',
}
const SESSAO_EXPIRADA = 'Sua sessão expirou. Saia e entre de novo.'
const MENSAGEM_PADRAO = 'Não foi possível concluir. Tente de novo em instantes.'

export async function chamarFuncao<T>(nome: string, corpo: Record<string, unknown>): Promise<T> {
  const { data, error } = await supabase.functions.invoke<T>(nome, { body: corpo })
  if (!error) return data as T

  if (error instanceof FunctionsHttpError) {
    if (error.context.status === 401) throw new Error(SESSAO_EXPIRADA)
    const resposta = await error.context.json().catch(() => null)
    throw new Error(MENSAGENS[resposta?.erro] ?? MENSAGEM_PADRAO)
  }
  throw new Error(MENSAGEM_PADRAO)
}
