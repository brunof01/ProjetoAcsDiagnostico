// Login, saída e operador logado no painel. Qualquer recusa de login, inclusive de conta que não é de operador, gera a mesma mensagem.

import type { Session } from '@supabase/supabase-js'
import { useEffect, useState } from 'react'
import { supabase } from './supabase'

export type Operador = { email: string }

const CREDENCIAIS_INVALIDAS = 'E-mail ou senha incorretos.'

function operadorDa(sessao: Session | null): Operador | null {
  return sessao?.user.app_metadata.papel === 'operador' ? { email: sessao.user.email ?? '' } : null
}

export function useOperador() {
  const [operador, setOperador] = useState<Operador | null>(null)
  const [carregando, setCarregando] = useState(true)

  useEffect(() => {
    const { data } = supabase.auth.onAuthStateChange((_evento, sessao) => {
      setOperador(operadorDa(sessao))
      setCarregando(false)
    })
    return () => data.subscription.unsubscribe()
  }, [])

  return { operador, carregando }
}

export async function entrar(email: string, senha: string): Promise<void> {
  const { data, error } = await supabase.auth.signInWithPassword({ email: email.trim(), password: senha })
  if (error) {
    throw new Error(
      error.status === 429
        ? 'Muitas tentativas. Aguarde alguns minutos e tente de novo.'
        : error.status && error.status < 500
          ? CREDENCIAIS_INVALIDAS
          : 'Não foi possível entrar. Tente de novo em instantes.',
    )
  }
  if (!operadorDa(data.session)) {
    await sair()
    throw new Error(CREDENCIAIS_INVALIDAS)
  }
}

export async function sair(): Promise<void> {
  await supabase.auth.signOut({ scope: 'local' })
}
