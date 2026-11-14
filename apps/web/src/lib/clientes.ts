// Cliente como o painel lê do banco e a situação exibida no selo da lista e da ficha.

export type Cliente = {
  id: string
  cpf: string
  nome: string
  ativo: boolean
  deve_trocar_senha: boolean
  senha_temp_expira_em: string | null
}

export const COLUNAS_CLIENTE = 'id, cpf, nome, ativo, deve_trocar_senha, senha_temp_expira_em'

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
