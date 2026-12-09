// Dados do dashboard do Início e da lista de clientes: os diagnósticos do período (de todos os clientes ou de um só) e o último de cada cliente, com as medidas e os pontos de atenção de cada um, e a situação dos clientes.

import { situacaoDe, type Cliente } from './clientes'
import type {
  DadosConexao,
  DadosLatencia,
  DadosVelocidade,
  DadosWifiAtual,
  Faixa,
  Resultado,
} from './diagnosticos'
import { avaliar, contextoDe, type Achado, type Regra } from './interpretacao'
import { limitesDoPeriodo, type Periodo } from './periodo'
import { descreverAparelho, type Aparelho, type StatusSessao } from './sessoes'
import { supabase } from './supabase'
import { useTempoReal } from './useTempoReal'

export type Medidas = {
  downloadMbps?: number
  uploadMbps?: number
  latenciaRoteadorMs?: number
  latenciaInternetMs?: number
  sinalDbm?: number
  faixa?: Faixa
  conexao?: DadosConexao['tipo_conexao']
}

export type DiagnosticoDoPainel = {
  id: string
  clienteId: string | null
  clienteNome: string
  status: StatusSessao
  criadoEm: Date
  duracaoSeg?: number
  aparelho?: string
  medidas: Medidas
  achados: Achado[]
  /** Regras que apareceram, sem repetir, para contar os pontos de atenção mais comuns. */
  regras: Regra[]
}

export type OpcaoCliente = { id: string; nome: string }

export type DadosDashboard = {
  diagnosticos: DiagnosticoDoPainel[]
  /** Contagem por situação; só vem na visão de todos os clientes. */
  situacaoClientes: { texto: string; quantidade: number }[] | null
  totalClientes: number | null
  /** Verdadeiro se o período tinha mais linhas do que o painel carrega de uma vez. */
  cortado: boolean
}

const TAMANHO_PAGINA = 1000
const LIMITE_LINHAS = 20000
const FALHA = 'Não foi possível carregar o dashboard. Tente recarregar a página.'
const SITUACOES = ['Ativo', 'Aguardando troca de senha', 'Senha temporária expirada', 'Bloqueado']
const COLUNAS_SESSAO = 'id, status, aparelho, criado_em, iniciado_em, finalizado_em, cliente:clientes(id, nome)'
const COLUNAS_RESULTADO = 'id, sessao_id, tipo, status, dados, erro, iniciado_em, concluido_em'
// Um diagnóstico aberto no último dia do intervalo pode mandar resultados depois da meia-noite.
const FOLGA_RESULTADOS_MS = 24 * 60 * 60 * 1000

// O tipo que o Supabase deduz das consultas com o cliente junto não bate com o formato real das linhas; quem chama diz o formato em T.
type Pagina = PromiseLike<{ data: unknown; error: unknown }>

async function todasAsLinhas<T>(pedir: (de: number, ate: number) => Pagina) {
  const linhas: T[] = []
  for (let de = 0; de < LIMITE_LINHAS; de += TAMANHO_PAGINA) {
    const { data, error } = await pedir(de, de + TAMANHO_PAGINA - 1)
    if (error) throw new Error(FALHA)
    const pagina = (data ?? []) as T[]
    linhas.push(...pagina)
    if (pagina.length < TAMANHO_PAGINA) return { linhas, cortado: false }
  }
  return { linhas, cortado: true }
}

type LinhaSessao = {
  id: string
  status: StatusSessao
  aparelho: Aparelho | null
  criado_em: string
  iniciado_em: string | null
  finalizado_em: string | null
  cliente: { id: string; nome: string } | null
}

type LinhaResultado = Resultado & { sessao_id: string }

export async function listarClientesDoFiltro(): Promise<OpcaoCliente[]> {
  const { linhas } = await todasAsLinhas<OpcaoCliente>((de, ate) =>
    supabase.from('clientes').select('id, nome').order('nome').range(de, ate),
  )
  return linhas
}

export async function carregarDashboard(periodo: Periodo, clienteId: string | null): Promise<DadosDashboard> {
  const { inicio, fim } = limitesDoPeriodo(periodo)

  const sessoes = await todasAsLinhas<LinhaSessao>((de, ate) => {
    let consulta = supabase.from('sessoes_diagnostico').select(COLUNAS_SESSAO)
    if (inicio) consulta = consulta.gte('criado_em', inicio.toISOString())
    if (fim) consulta = consulta.lt('criado_em', fim.toISOString())
    if (clienteId) consulta = consulta.eq('cliente_id', clienteId)
    return consulta.order('criado_em', { ascending: false }).range(de, ate)
  })

  const resultados = await todasAsLinhas<LinhaResultado>((de, ate) => {
    let consulta = supabase
      .from('resultados_teste')
      .select(clienteId ? `${COLUNAS_RESULTADO}, sessoes_diagnostico!inner(cliente_id)` : COLUNAS_RESULTADO)
    if (inicio) consulta = consulta.gte('recebido_em', inicio.toISOString())
    if (fim) consulta = consulta.lt('recebido_em', new Date(fim.getTime() + FOLGA_RESULTADOS_MS).toISOString())
    if (clienteId) consulta = consulta.eq('sessoes_diagnostico.cliente_id', clienteId)
    return consulta.order('iniciado_em').range(de, ate)
  })

  const porSessao = new Map<string, Resultado[]>()
  for (const linha of resultados.linhas) porSessao.set(linha.sessao_id, [...(porSessao.get(linha.sessao_id) ?? []), linha])

  const diagnosticos = sessoes.linhas.map((sessao) => montar(sessao, porSessao.get(sessao.id) ?? []))

  let situacaoClientes: DadosDashboard['situacaoClientes'] = null
  let totalClientes: number | null = null
  if (!clienteId) {
    const clientes = await todasAsLinhas<Cliente>((de, ate) =>
      supabase.from('clientes').select('id, cpf, nome, ativo, deve_trocar_senha, senha_temp_expira_em').range(de, ate),
    )
    const contagem = new Map<string, number>()
    for (const cliente of clientes.linhas) {
      const { texto } = situacaoDe(cliente)
      contagem.set(texto, (contagem.get(texto) ?? 0) + 1)
    }
    situacaoClientes = SITUACOES.map((texto) => ({ texto, quantidade: contagem.get(texto) ?? 0 }))
    totalClientes = clientes.linhas.length
  }

  return { diagnosticos, situacaoClientes, totalClientes, cortado: sessoes.cortado || resultados.cortado }
}

/** O diagnóstico mais recente de cada cliente da lista; quem nunca fez um fica de fora do mapa. */
export async function buscarUltimosDiagnosticos(clienteIds: string[]): Promise<Map<string, DiagnosticoDoPainel>> {
  const ultimos = new Map<string, DiagnosticoDoPainel>()
  if (clienteIds.length === 0) return ultimos

  const sessoes = await todasAsLinhas<LinhaSessao & { cliente_id: string }>((de, ate) =>
    supabase
      .from('sessoes_diagnostico')
      .select(`cliente_id, ${COLUNAS_SESSAO}`)
      .in('cliente_id', clienteIds)
      .order('criado_em', { ascending: false })
      .range(de, ate),
  )
  const porCliente = new Map<string, LinhaSessao>()
  for (const sessao of sessoes.linhas) if (!porCliente.has(sessao.cliente_id)) porCliente.set(sessao.cliente_id, sessao)

  const comInicio = [...porCliente.values()].filter((sessao) => sessao.iniciado_em).map((sessao) => sessao.id)
  const resultados = comInicio.length
    ? await todasAsLinhas<LinhaResultado>((de, ate) =>
        supabase.from('resultados_teste').select(COLUNAS_RESULTADO).in('sessao_id', comInicio).order('iniciado_em').range(de, ate),
      )
    : { linhas: [] }
  for (const [clienteId, sessao] of porCliente) {
    ultimos.set(clienteId, montar(sessao, resultados.linhas.filter((linha) => linha.sessao_id === sessao.id)))
  }
  return ultimos
}

function media(valores: (number | undefined)[]): number | undefined {
  const validos = valores.filter((valor): valor is number => valor !== undefined)
  return validos.length ? validos.reduce((soma, valor) => soma + valor, 0) / validos.length : undefined
}

function montar(sessao: LinhaSessao, resultados: Resultado[]): DiagnosticoDoPainel {
  const dadosDe = <T>(tipo: Resultado['tipo']) => resultados.find((r) => r.tipo === tipo && r.dados)?.dados as T | undefined
  const velocidade = dadosDe<DadosVelocidade>('velocidade')
  const wifi = dadosDe<DadosWifiAtual>('wifi_atual')
  const latencias = resultados
    .filter((r) => r.tipo === 'latencia' && r.dados)
    .map((r) => r.dados as DadosLatencia)
    .filter((dados) => dados.recebidos !== 0)
  const contexto = contextoDe(resultados)
  const achados = resultados.flatMap((resultado) => avaliar(resultado, contexto).achados)
  const duracao =
    sessao.status === 'concluido' && sessao.iniciado_em && sessao.finalizado_em
      ? (new Date(sessao.finalizado_em).getTime() - new Date(sessao.iniciado_em).getTime()) / 1000
      : undefined

  return {
    id: sessao.id,
    clienteId: sessao.cliente?.id ?? null,
    clienteNome: sessao.cliente?.nome ?? 'Cliente excluído',
    status: sessao.status,
    criadoEm: new Date(sessao.criado_em),
    duracaoSeg: duracao,
    aparelho: sessao.aparelho ? descreverAparelho(sessao.aparelho) : undefined,
    medidas: {
      downloadMbps: velocidade?.download_mbps,
      uploadMbps: velocidade?.upload_mbps,
      latenciaRoteadorMs: media(latencias.filter((d) => d.alvo === 'gateway').map((d) => d.rtt_ms?.media)),
      latenciaInternetMs: media(latencias.filter((d) => d.alvo === 'internet').map((d) => d.rtt_ms?.media)),
      sinalDbm: wifi?.rssi_dbm,
      faixa: wifi?.faixa,
      conexao: contexto.conexao?.tipo_conexao,
    },
    achados,
    regras: [...new Set(achados.map((achado) => achado.regra))],
  }
}

export function useDashboardAoVivo(aoMudar: () => void) {
  useTempoReal('sessoes_diagnostico', undefined, aoMudar)
  useTempoReal('resultados_teste', undefined, aoMudar)
}
