// Período e cliente do botão Filtro, lidos e escritos no endereço da página para a escolha sobreviver ao recarregar e poder ser levada a outra tela.

import { useMemo } from 'react'
import { useSearchParams } from 'react-router'
import { VALOR_DIAS, lerPeriodo, type Periodo } from '../lib/periodo'

export type EstadoDoFiltro = {
  periodo: Periodo
  clienteId: string | null
  /** Muda quando o período ou o cliente mudam; serve para saber se os dados na tela são do filtro atual. */
  chave: string
  /** O filtro escrito por extenso para levar a outra tela, com o período mesmo quando ele é o padrão desta. */
  endereco: string
  valor: string
  padrao: string
  trocar: (mudancas: Record<string, string | null>) => void
}

/** Lê do endereço o período e o cliente escolhidos; padrao é o valor de ?periodo= quando ele não está no endereço. */
export function useFiltro(padrao: string): EstadoDoFiltro {
  const [parametros, setParametros] = useSearchParams()
  const valor = parametros.get('periodo') ?? padrao
  const de = parametros.get('de')
  const ate = parametros.get('ate')
  const clienteId = parametros.get('cliente')
  const periodo = useMemo(() => lerPeriodo(valor, de, ate, padrao), [valor, de, ate, padrao])

  const completo = new URLSearchParams({ periodo: valor })
  if (valor === VALOR_DIAS && de && ate) {
    completo.set('de', de)
    completo.set('ate', ate)
  }
  if (clienteId) completo.set('cliente', clienteId)

  function trocar(mudancas: Record<string, string | null>) {
    const novos = new URLSearchParams(parametros)
    for (const [campo, novo] of Object.entries(mudancas)) {
      if (novo) novos.set(campo, novo)
      else novos.delete(campo)
    }
    setParametros(novos, { replace: true })
  }

  return {
    periodo,
    clienteId,
    chave: `${valor}|${de ?? ''}|${ate ?? ''}|${clienteId ?? ''}`,
    endereco: completo.toString(),
    valor,
    padrao,
    trocar,
  }
}
