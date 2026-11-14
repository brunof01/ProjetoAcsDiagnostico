// Regras dos clientes: CPF, e-mail interno do Auth, senha temporária e busca do cliente alvo.

import type { SupabaseContext } from 'npm:@supabase/server@1'
import type { Corpo } from './http.ts'

const DOMINIO_EMAIL = 'clientes.acsdiag.local'
const ALFABETO_SENHA = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'
const TAMANHO_SENHA = 8
const VALIDADE_SENHA_HORAS = 72
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i

export function normalizarCpf(valor: unknown): string | null {
  if (typeof valor !== 'string') return null
  const cpf = valor.replace(/[.\-\s]/g, '')
  return cpfValido(cpf) ? cpf : null
}

function cpfValido(cpf: string): boolean {
  if (!/^\d{11}$/.test(cpf) || /^(\d)\1{10}$/.test(cpf)) return false
  const digitos = [...cpf].map(Number)
  const verificador = (quantidade: number) => {
    const soma = digitos
      .slice(0, quantidade)
      .reduce((total, digito, i) => total + digito * (quantidade + 1 - i), 0)
    const resto = (soma * 10) % 11
    return resto === 10 ? 0 : resto
  }
  return verificador(9) === digitos[9] && verificador(10) === digitos[10]
}

export function emailInterno(cpf: string): string {
  return `${cpf}@${DOMINIO_EMAIL}`
}

export function gerarSenhaTemporaria(): string {
  const limite = 256 - (256 % ALFABETO_SENHA.length)
  let senha = ''
  while (senha.length < TAMANHO_SENHA) {
    for (const byte of crypto.getRandomValues(new Uint8Array(TAMANHO_SENHA))) {
      if (byte < limite && senha.length < TAMANHO_SENHA) {
        senha += ALFABETO_SENHA[byte % ALFABETO_SENHA.length]
      }
    }
  }
  return senha
}

export function validadeSenhaTemporaria(): string {
  return new Date(Date.now() + VALIDADE_SENHA_HORAS * 60 * 60 * 1000).toISOString()
}

export function lerClienteId(corpo: Corpo): string | null {
  const id = corpo.cliente_id
  return typeof id === 'string' && UUID.test(id) ? id : null
}

export async function buscarCliente(ctx: SupabaseContext, id: string) {
  const { data, error } = await ctx.supabaseAdmin
    .from('clientes')
    .select('cpf, ativo, deve_trocar_senha, senha_temp_expira_em, termo_aceito_em')
    .eq('id', id)
    .maybeSingle()
  if (error) throw error
  return data
}
