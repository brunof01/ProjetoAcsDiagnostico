// Base das Edge Functions: só aceita POST com JSON, confere o papel de quem chamou e padroniza as respostas.

import { type SupabaseContext, withSupabase } from 'npm:@supabase/server@1'

type Papel = 'operador' | 'cliente'
export type Corpo = Record<string, unknown>
type Tratador = (corpo: Corpo, ctx: SupabaseContext, req: Request) => Promise<Response>

export function responder(dados: unknown, status = 200): Response {
  return Response.json(dados, { status })
}

export function falhar(status: number, codigo: string): Response {
  return Response.json({ erro: codigo }, { status })
}

async function lerCorpo(req: Request): Promise<Corpo | null> {
  try {
    const corpo = await req.json()
    return corpo !== null && typeof corpo === 'object' && !Array.isArray(corpo) ? corpo : null
  } catch {
    return null
  }
}

export function funcaoPara(papel: Papel, tratar: Tratador) {
  return {
    fetch: withSupabase({ auth: 'user' }, async (req, ctx) => {
      if (req.method !== 'POST') return falhar(405, 'metodo_nao_permitido')
      if (ctx.jwtClaims?.app_metadata?.papel !== papel) return falhar(403, 'sem_permissao')

      const corpo = await lerCorpo(req)
      if (!corpo) return falhar(400, 'corpo_invalido')

      try {
        return await tratar(corpo, ctx, req)
      } catch (erro) {
        console.error(erro)
        return falhar(500, 'erro_interno')
      }
    }),
  }
}
