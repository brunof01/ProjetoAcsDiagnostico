// Cadastra um cliente: cria o usuário no Auth com o e-mail interno e a senha temporária e grava a linha em clientes.

import { emailInterno, gerarSenhaTemporaria, normalizarCpf, validadeSenhaTemporaria } from '../_shared/clientes.ts'
import { falhar, funcaoPara, responder } from '../_shared/http.ts'

export default funcaoPara('operador', async (corpo, ctx) => {
  const cpf = normalizarCpf(corpo.cpf)
  if (!cpf) return falhar(400, 'cpf_invalido')

  const nome = typeof corpo.nome === 'string' ? corpo.nome.trim() : ''
  if (!nome || nome.length > 120) return falhar(400, 'nome_invalido')

  const senha = gerarSenhaTemporaria()
  const { data, error } = await ctx.supabaseAdmin.auth.admin.createUser({
    email: emailInterno(cpf),
    password: senha,
    email_confirm: true,
    app_metadata: { papel: 'cliente' },
  })
  if (error) {
    if (error.code === 'email_exists') return falhar(409, 'cpf_ja_cadastrado')
    throw error
  }

  const { error: erroGravacao } = await ctx.supabaseAdmin.from('clientes').insert({
    id: data.user.id,
    cpf,
    nome,
    senha_temp_expira_em: validadeSenhaTemporaria(),
    criado_por: ctx.userClaims?.id,
  })
  if (erroGravacao) {
    await ctx.supabaseAdmin.auth.admin.deleteUser(data.user.id)
    if (erroGravacao.code === '23505') return falhar(409, 'cpf_ja_cadastrado')
    throw erroGravacao
  }

  return responder({ id: data.user.id, senha_temporaria: senha }, 201)
})
