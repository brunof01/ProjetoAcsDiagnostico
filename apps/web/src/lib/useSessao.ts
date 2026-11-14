// Sessão do usuário logado no painel, atualizada quando ele entra, sai ou o token é renovado.

import type { Session } from '@supabase/supabase-js'
import { useEffect, useState } from 'react'
import { supabase } from './supabase'

export function ehOperador(sessao: Session | null): boolean {
  return sessao?.user.app_metadata.papel === 'operador'
}

export function useSessao() {
  const [sessao, setSessao] = useState<Session | null>(null)
  const [carregando, setCarregando] = useState(true)

  useEffect(() => {
    const { data } = supabase.auth.onAuthStateChange((_evento, novaSessao) => {
      setSessao(novaSessao)
      setCarregando(false)
    })
    return () => data.subscription.unsubscribe()
  }, [])

  return { sessao, carregando }
}
