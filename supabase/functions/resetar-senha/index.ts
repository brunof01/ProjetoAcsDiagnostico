// Gera uma nova senha temporária para o cliente, exige a troca no próximo acesso e o desconecta dos aparelhos.

import { buscarCliente, gerarSenhaTemporaria, lerClienteId, validadeSenhaTemporaria } from '../_shared/clientes.ts'
import { falhar, funcaoPara, responder } from '../_shared/http.ts'

export default funcaoPara('operador', async (corpo, ctx) => {
  const id = lerClienteId(corpo)
  if (!id) return falhar(400, 'cliente_invalido')
  if (!(await buscarCliente(ctx, id))) return falhar(404, 'cliente_nao_encontrado')

  const senha = gerarSenhaTemporaria()
  const { error } = await ctx.supabaseAdmin.auth.admin.updateUserById(id, { password: senha })
  if (error) throw error

  const { error: erroGravacao } = await ctx.supabaseAdmin
    .from('clientes')
    .update({ deve_trocar_senha: true, senha_temp_expira_em: validadeSenhaTemporaria() })
    .eq('id', id)
  if (erroGravacao) throw erroGravacao

  const { error: erroSessoes } = await ctx.supabaseAdmin.rpc('encerrar_sessoes', { usuario_id: id })
  if (erroSessoes) throw erroSessoes

  return responder({ senha_temporaria: senha })
})
