// Contas do dashboard sobre a lista de diagnósticos: totais, médias, agrupamento por dia ou mês e contagens para os gráficos.

import type { DiagnosticoDoPainel, Medidas } from './dashboard'
import { REGRAS, type Regra } from './interpretacao'
import { ATIVAS, type StatusSessao } from './sessoes'

type Diagnostico = DiagnosticoDoPainel

export function formatarDuracao(segundos: number | undefined): string {
  if (segundos === undefined) return '—'
  const minutos = Math.floor(segundos / 60)
  const resto = Math.round(segundos % 60)
  return minutos > 0 ? `${minutos} min ${String(resto).padStart(2, '0')} s` : `${resto} s`
}

const DIA = new Intl.DateTimeFormat('pt-BR', { day: '2-digit', month: '2-digit' })
const DIA_HORA = new Intl.DateTimeFormat('pt-BR', { day: '2-digit', month: '2-digit', hour: '2-digit', minute: '2-digit' })

const MES = new Intl.DateTimeFormat('pt-BR', { month: 'short', year: '2-digit' })

export const formatarDia = (data: Date) => DIA.format(data)
export const formatarMes = (data: Date) => MES.format(data).replace('. de ', '/').replace(' de ', '/')
export const formatarDiaHora = (data: Date) => DIA_HORA.format(data)

function media(valores: (number | undefined)[]): number | undefined {
  const validos = valores.filter((valor): valor is number => valor !== undefined)
  return validos.length ? validos.reduce((soma, valor) => soma + valor, 0) / validos.length : undefined
}

export const temMedidas = (d: Diagnostico) => Object.values(d.medidas).some((valor) => valor !== undefined)

const numeros = (lista: Diagnostico[], campo: keyof Medidas) => lista.map((d) => d.medidas[campo] as number | undefined)

export function resumo(diagnosticos: Diagnostico[]) {
  const concluidos = diagnosticos.filter((d) => d.status === 'concluido')
  const medidos = diagnosticos.filter(temMedidas)
  return {
    total: diagnosticos.length,
    concluidos: concluidos.length,
    taxaConclusao: diagnosticos.length ? (concluidos.length / diagnosticos.length) * 100 : undefined,
    emAndamento: diagnosticos.filter((d) => ATIVAS.includes(d.status)).length,
    clientesAtendidos: new Set(diagnosticos.map((d) => d.clienteId)).size,
    medidos: medidos.length,
    comAtencao: medidos.filter((d) => d.achados.length > 0).length,
    downloadMedio: media(numeros(medidos, 'downloadMbps')),
    uploadMedio: media(numeros(medidos, 'uploadMbps')),
    latenciaInternetMedia: media(numeros(medidos, 'latenciaInternetMs')),
    latenciaRoteadorMedia: media(numeros(medidos, 'latenciaRoteadorMs')),
    duracaoMedia: media(concluidos.map((d) => d.duracaoSeg)),
  }
}

function chaveDoDia(data: Date) {
  return `${data.getFullYear()}-${data.getMonth()}-${data.getDate()}`
}

function chaveDoMes(data: Date) {
  return `${data.getFullYear()}-${data.getMonth()}`
}

const ouNulo = (valor: number | undefined) => valor ?? null

// Acima disso as colunas ficam finas demais para ler; o gráfico passa a juntar os diagnósticos por mês.
const MAX_DIAS_NO_GRAFICO = 92

/** Diagnósticos de cada dia entre primeiro e ultimo (inclusos), ou de cada mês se o intervalo for longo. */
export function porDia(diagnosticos: Diagnostico[], primeiro: Date, ultimo: Date) {
  const inicio = new Date(primeiro)
  inicio.setHours(0, 0, 0, 0)
  const fim = new Date(ultimo)
  fim.setHours(0, 0, 0, 0)
  const porMes = Math.round((fim.getTime() - inicio.getTime()) / 86400000) + 1 > MAX_DIAS_NO_GRAFICO
  const chave = porMes ? chaveDoMes : chaveDoDia
  const datas: Date[] = []
  for (const data = porMes ? new Date(inicio.getFullYear(), inicio.getMonth(), 1) : new Date(inicio); data <= fim; ) {
    datas.push(new Date(data))
    if (porMes) data.setMonth(data.getMonth() + 1)
    else data.setDate(data.getDate() + 1)
  }
  const grupos = new Map<string, Diagnostico[]>()
  for (const d of diagnosticos) grupos.set(chave(d.criadoEm), [...(grupos.get(chave(d.criadoEm)) ?? []), d])
  const doGrupo = datas.map((data) => grupos.get(chave(data)) ?? [])
  const mediaDoGrupo = (campo: keyof Medidas) => doGrupo.map((lista) => ouNulo(media(numeros(lista, campo))))
  return {
    porMes,
    rotulos: datas.map(porMes ? formatarMes : formatarDia),
    concluidos: doGrupo.map((lista) => lista.filter((d) => d.status === 'concluido').length),
    outros: doGrupo.map((lista) => lista.filter((d) => d.status !== 'concluido').length),
    download: mediaDoGrupo('downloadMbps'),
    upload: mediaDoGrupo('uploadMbps'),
    latenciaRoteador: mediaDoGrupo('latenciaRoteadorMs'),
    latenciaInternet: mediaDoGrupo('latenciaInternetMs'),
  }
}

export function porDiagnostico(diagnosticos: Diagnostico[]) {
  const medidos = diagnosticos.filter(temMedidas).sort((a, b) => a.criadoEm.getTime() - b.criadoEm.getTime())
  const campo = (nome: keyof Medidas) => numeros(medidos, nome).map(ouNulo)
  return {
    rotulos: medidos.map((d) => formatarDiaHora(d.criadoEm)),
    download: campo('downloadMbps'),
    upload: campo('uploadMbps'),
    latenciaRoteador: campo('latenciaRoteadorMs'),
    latenciaInternet: campo('latenciaInternetMs'),
  }
}

const RESULTADOS: { rotulo: string; status: StatusSessao[] }[] = [
  { rotulo: 'Concluídos', status: ['concluido'] },
  { rotulo: 'Em andamento', status: ATIVAS },
  { rotulo: 'Interrompidos', status: ['interrompido'] },
  { rotulo: 'Expirados sem uso', status: ['expirado'] },
  { rotulo: 'Cancelados', status: ['cancelado'] },
  { rotulo: 'Invalidados (5 erros)', status: ['invalidado'] },
]

export type Item = { rotulo: string; valor: number }

export function resultadoDosDiagnosticos(diagnosticos: Diagnostico[]): Item[] {
  return RESULTADOS.map(({ rotulo, status }) => ({
    rotulo,
    valor: diagnosticos.filter((d) => status.includes(d.status)).length,
  })).filter((item) => item.valor > 0)
}

export function pontosDeAtencao(diagnosticos: Diagnostico[]): Item[] {
  const contagem = new Map<Regra, number>()
  for (const d of diagnosticos) for (const regra of d.regras) contagem.set(regra, (contagem.get(regra) ?? 0) + 1)
  return [...contagem.entries()].sort((a, b) => b[1] - a[1]).map(([regra, valor]) => ({ rotulo: REGRAS[regra], valor }))
}

const FAIXAS_DE_SINAL = [
  { rotulo: 'Excelente (−50 dBm ou mais)', minimo: -50 },
  { rotulo: 'Bom (−50 a −60 dBm)', minimo: -60 },
  { rotulo: 'Razoável (−60 a −70 dBm)', minimo: -70 },
  { rotulo: 'Fraco (abaixo de −70 dBm)', minimo: -Infinity },
]

export function distribuicaoDoSinal(diagnosticos: Diagnostico[]): Item[] {
  const sinais = numeros(diagnosticos, 'sinalDbm').filter((valor): valor is number => valor !== undefined)
  return FAIXAS_DE_SINAL.map((faixa, indice) => ({
    rotulo: faixa.rotulo,
    valor: sinais.filter((sinal) => sinal >= faixa.minimo && (indice === 0 || sinal < FAIXAS_DE_SINAL[indice - 1].minimo))
      .length,
  }))
}

function contar(diagnosticos: Diagnostico[], ler: (d: Diagnostico) => string | undefined) {
  const contagem = new Map<string, number>()
  for (const d of diagnosticos) {
    const valor = ler(d)
    if (valor !== undefined) contagem.set(valor, (contagem.get(valor) ?? 0) + 1)
  }
  return contagem
}

export function faixasDoWifi(diagnosticos: Diagnostico[]): Item[] {
  const contagem = contar(diagnosticos, (d) => d.medidas.faixa)
  return [
    { rotulo: '2,4 GHz', valor: contagem.get('2.4') ?? 0 },
    { rotulo: '5 GHz', valor: contagem.get('5') ?? 0 },
    { rotulo: '6 GHz', valor: contagem.get('6') ?? 0 },
  ]
}

export function tiposDeConexao(diagnosticos: Diagnostico[]): Item[] {
  const contagem = contar(diagnosticos, (d) => d.medidas.conexao)
  const wifi = contagem.get('wifi') ?? 0
  const movel = contagem.get('movel') ?? 0
  const total = [...contagem.values()].reduce((soma, valor) => soma + valor, 0)
  return [
    { rotulo: 'Wi-Fi', valor: wifi },
    { rotulo: 'Dados móveis', valor: movel },
    { rotulo: 'Outra', valor: total - wifi - movel },
  ]
}

export function aparelhosMaisUsados(diagnosticos: Diagnostico[], quantos = 6): Item[] {
  const porCliente = new Map<string, string>()
  for (const d of diagnosticos) if (d.aparelho) porCliente.set(`${d.clienteId}|${d.aparelho}`, d.aparelho.split(',')[0])
  const contagem = new Map<string, number>()
  for (const modelo of porCliente.values()) contagem.set(modelo, (contagem.get(modelo) ?? 0) + 1)
  return [...contagem.entries()]
    .sort((a, b) => b[1] - a[1])
    .slice(0, quantos)
    .map(([rotulo, valor]) => ({ rotulo, valor }))
}
