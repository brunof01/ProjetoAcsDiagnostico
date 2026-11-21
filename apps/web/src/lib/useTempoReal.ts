// Assina as mudanças de uma tabela pelo Realtime; avisa também ao conectar e, se o Realtime cair, passa a avisar a cada 3 s até ele voltar.

import { useEffect, useRef } from 'react'
import { supabase } from './supabase'

const INTERVALO_RESERVA_MS = 3000

export function useTempoReal(tabela: string, filtro: string | undefined, aoMudar: () => void) {
  const avisar = useRef(aoMudar)

  useEffect(() => {
    avisar.current = aoMudar
  })

  useEffect(() => {
    let reserva: ReturnType<typeof setInterval> | undefined
    const pararReserva = () => {
      clearInterval(reserva)
      reserva = undefined
    }

    const canal = supabase
      .channel(`${tabela}-${crypto.randomUUID()}`)
      .on('postgres_changes', { event: '*', schema: 'public', table: tabela, filter: filtro }, () => avisar.current())
      .subscribe((status) => {
        if (status === 'SUBSCRIBED') {
          pararReserva()
          avisar.current()
        } else if ((status === 'CHANNEL_ERROR' || status === 'TIMED_OUT') && !reserva) {
          avisar.current()
          reserva = setInterval(() => avisar.current(), INTERVALO_RESERVA_MS)
        }
      })

    return () => {
      pararReserva()
      supabase.removeChannel(canal)
    }
  }, [tabela, filtro])
}
