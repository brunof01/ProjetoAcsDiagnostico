// Exclui o cliente: apaga o usuário do Auth, e a linha em clientes e os diagnósticos dele vão junto em cascata.

import { buscarCliente, lerClienteId } from '../_shared/clientes.ts'
import { falhar, funcaoPara, responder } from '../_shared/http.ts'

export default funcaoPara('operador', async (corpo, ctx) => {
  const id = lerClienteId(corpo)
  if (!id) return falhar(400, 'cliente_invalido')
  if (!(await buscarCliente(ctx, id))) return falhar(404, 'cliente_nao_encontrado')

  const { error } = await ctx.supabaseAdmin.auth.admin.deleteUser(id)
  if (error) throw error

  return responder({ excluido: true })
})
