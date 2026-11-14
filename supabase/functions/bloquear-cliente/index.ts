// Bloqueia ou desbloqueia o login do cliente no Auth e atualiza o campo ativo; ao bloquear, desconecta os aparelhos.

import { buscarCliente, lerClienteId } from '../_shared/clientes.ts'
import { falhar, funcaoPara, responder } from '../_shared/http.ts'

const BAN_SEM_PRAZO = '876000h'

export default funcaoPara('operador', async (corpo, ctx) => {
  const id = lerClienteId(corpo)
  if (!id) return falhar(400, 'cliente_invalido')

  const bloquear = corpo.bloquear
  if (typeof bloquear !== 'boolean') return falhar(400, 'bloquear_invalido')
  if (!(await buscarCliente(ctx, id))) return falhar(404, 'cliente_nao_encontrado')

  const { error } = await ctx.supabaseAdmin.auth.admin.updateUserById(id, {
    ban_duration: bloquear ? BAN_SEM_PRAZO : 'none',
  })
  if (error) throw error

  const { error: erroGravacao } = await ctx.supabaseAdmin.from('clientes').update({ ativo: !bloquear }).eq('id', id)
  if (erroGravacao) throw erroGravacao

  if (bloquear) {
    const { error: erroSessoes } = await ctx.supabaseAdmin.rpc('encerrar_sessoes', { usuario_id: id })
    if (erroSessoes) throw erroSessoes
  }

  return responder({ ativo: !bloquear })
})
