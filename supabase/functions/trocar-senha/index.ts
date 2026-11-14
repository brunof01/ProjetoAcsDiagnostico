// Primeiro acesso do cliente: troca a senha temporária pela definitiva e registra o aceite do termo de uso.

import { buscarCliente } from '../_shared/clientes.ts'
import { falhar, funcaoPara, responder } from '../_shared/http.ts'

const TAMANHO_MINIMO = 8
const TAMANHO_MAXIMO = 72

export default funcaoPara('cliente', async (corpo, ctx, req) => {
  const token = req.headers.get('Authorization')?.replace(/^Bearer /i, '') ?? ''
  const { error: erroSessao } = await ctx.supabaseAdmin.auth.getUser(token)
  if (erroSessao) {
    if (erroSessao.status && erroSessao.status < 500) return falhar(401, 'sessao_encerrada')
    throw erroSessao
  }

  const id = ctx.userClaims?.id
  const cliente = id ? await buscarCliente(ctx, id) : null
  if (!id || !cliente) return falhar(404, 'cliente_nao_encontrado')
  if (!cliente.ativo) return falhar(403, 'cliente_bloqueado')
  if (!cliente.deve_trocar_senha) return falhar(409, 'troca_nao_pendente')
  if (cliente.senha_temp_expira_em && new Date(cliente.senha_temp_expira_em) < new Date()) {
    return falhar(403, 'senha_expirada')
  }

  const termoPendente = cliente.termo_aceito_em === null
  if (termoPendente && corpo.aceitou_termo !== true) return falhar(400, 'termo_nao_aceito')

  const novaSenha = corpo.nova_senha
  if (typeof novaSenha !== 'string' || novaSenha.length < TAMANHO_MINIMO) return falhar(400, 'senha_curta')
  if (novaSenha.length > TAMANHO_MAXIMO) return falhar(400, 'senha_longa')
  if (novaSenha.replace(/[.\-\s]/g, '') === cliente.cpf) return falhar(400, 'senha_igual_cpf')

  const { data: igualTemporaria, error: erroConferencia } = await ctx.supabaseAdmin.rpc('senha_confere', {
    usuario_id: id,
    senha: novaSenha,
  })
  if (erroConferencia) throw erroConferencia
  if (igualTemporaria) return falhar(400, 'senha_igual_temporaria')

  const { error } = await ctx.supabaseAdmin.auth.admin.updateUserById(id, { password: novaSenha })
  if (error) throw error

  const mudancas: Record<string, unknown> = { deve_trocar_senha: false, senha_temp_expira_em: null }
  if (termoPendente) mudancas.termo_aceito_em = new Date().toISOString()

  const { error: erroGravacao } = await ctx.supabaseAdmin.from('clientes').update(mudancas).eq('id', id)
  if (erroGravacao) throw erroGravacao

  return responder({ trocada: true })
})
