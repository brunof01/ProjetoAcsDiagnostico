// Período dos filtros do Início e dos Diagnósticos: as opções, a leitura e a escrita no endereço da página (?periodo=, ?de=, ?ate=) e os limites de cada um.

export const ULTIMOS_DIAS = [7, 30, 90] as const

/** Tudo o que já foi feito, os últimos dias (1 é hoje) ou um intervalo escolhido no calendário, com de e ate inclusos. */
export type Periodo = { tipo: 'todos' } | { tipo: 'ultimos'; dias: number } | { tipo: 'intervalo'; de: Date; ate: Date }

// Valor de ?periodo= para o intervalo escolhido no calendário; os dias vão em ?de= e ?ate=.
export const VALOR_DIAS = 'dias'

export function opcoesDePeriodo(comHoje: boolean) {
  return [
    ...(comHoje ? [{ value: 'hoje', label: 'Hoje' }] : []),
    { value: 'todos', label: 'Todos os períodos' },
    ...ULTIMOS_DIAS.map((dias) => ({ value: String(dias), label: `Últimos ${dias} dias` })),
    { value: VALOR_DIAS, label: 'Selecionar dias' },
  ]
}

const DATA = new Intl.DateTimeFormat('pt-BR', { day: '2-digit', month: '2-digit', year: 'numeric' })
export const formatarData = (data: Date) => DATA.format(data)

function lerData(texto: string | null): Date | null {
  const partes = texto?.match(/^(\d{4})-(\d{2})-(\d{2})$/)
  if (!partes) return null
  const data = new Date(Number(partes[1]), Number(partes[2]) - 1, Number(partes[3]))
  return Number.isNaN(data.getTime()) ? null : data
}

export function escreverData(data: Date) {
  return `${data.getFullYear()}-${String(data.getMonth() + 1).padStart(2, '0')}-${String(data.getDate()).padStart(2, '0')}`
}

/** Lê o período do endereço; o que não for válido cai no padrão da tela. */
export function lerPeriodo(valor: string, de: string | null, ate: string | null, padrao: string): Periodo {
  if (valor === 'todos') return { tipo: 'todos' }
  if (valor === 'hoje') return { tipo: 'ultimos', dias: 1 }
  if (valor === VALOR_DIAS) {
    const inicio = lerData(de)
    const fim = lerData(ate)
    if (inicio && fim) return inicio <= fim ? { tipo: 'intervalo', de: inicio, ate: fim } : { tipo: 'intervalo', de: fim, ate: inicio }
  }
  const dias = ULTIMOS_DIAS.find((opcao) => opcao === Number(valor))
  if (dias) return { tipo: 'ultimos', dias }
  return valor === padrao ? { tipo: 'ultimos', dias: 30 } : lerPeriodo(padrao, null, null, padrao)
}

export function nomeDoPeriodo(periodo: Periodo) {
  if (periodo.tipo === 'todos') return 'Todos os períodos'
  if (periodo.tipo === 'ultimos') return periodo.dias === 1 ? 'Hoje' : `Últimos ${periodo.dias} dias`
  if (periodo.de.getTime() === periodo.ate.getTime()) return formatarData(periodo.de)
  return `${formatarData(periodo.de)} a ${formatarData(periodo.ate)}`
}

/** O período no fim de uma frase: "hoje", "nos últimos 7 dias", "de 01/12/2026 a 06/12/2026". */
export function noPeriodo(periodo: Periodo) {
  if (periodo.tipo === 'todos') return 'até hoje'
  if (periodo.tipo === 'ultimos') return periodo.dias === 1 ? 'hoje' : `nos últimos ${periodo.dias} dias`
  if (periodo.de.getTime() === periodo.ate.getTime()) return `em ${formatarData(periodo.de)}`
  return `de ${formatarData(periodo.de)} a ${formatarData(periodo.ate)}`
}

/** Primeiro instante do período e o instante logo depois do fim; nulo quando o período não tem esse limite. */
export function limitesDoPeriodo(periodo: Periodo): { inicio: Date | null; fim: Date | null } {
  if (periodo.tipo === 'todos') return { inicio: null, fim: null }
  if (periodo.tipo === 'intervalo') {
    const fim = new Date(periodo.ate)
    fim.setHours(0, 0, 0, 0)
    fim.setDate(fim.getDate() + 1)
    const inicio = new Date(periodo.de)
    inicio.setHours(0, 0, 0, 0)
    return { inicio, fim }
  }
  const inicio = new Date()
  inicio.setHours(0, 0, 0, 0)
  inicio.setDate(inicio.getDate() - (periodo.dias - 1))
  return { inicio, fim: null }
}
