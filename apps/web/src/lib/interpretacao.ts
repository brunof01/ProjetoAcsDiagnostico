// Interpretação automática dos resultados: nome, nível e mensagens de cada teste, calculados na hora de exibir, e os testes que ainda faltam chegar.

import type {
  DadosConexao,
  DadosDns,
  DadosLatencia,
  DadosTraceroute,
  DadosVelocidade,
  DadosWifiAtual,
  DadosWifiVizinhas,
  Resultado,
  TipoTeste,
} from './diagnosticos'
import { numero } from './formato'

export type Nivel = 'bom' | 'atencao' | 'problema' | 'indisponivel'

/** regra: qual regra gerou o achado, para contar os mais comuns no dashboard. */
export type Achado = { nivel: 'atencao' | 'problema'; mensagem: string; regra: Regra }

export type Regra =
  | 'dados_moveis'
  | 'vpn'
  | 'sinal_fraco'
  | 'faixa_lenta'
  | 'canal_congestionado'
  | 'latencia_local'
  | 'sem_resposta'
  | 'perda_so_roteador'
  | 'perda'
  | 'oscilacao'
  | 'dns_lento'
  | 'dns_falhou'
  | 'teste_falhou'

export const REGRAS: Record<Regra, string> = {
  dados_moveis: 'Em dados móveis',
  vpn: 'VPN ligada',
  sinal_fraco: 'Sinal Wi-Fi fraco',
  faixa_lenta: 'Na faixa de 2,4 GHz',
  canal_congestionado: 'Canal congestionado',
  latencia_local: 'Latência alta na rede local',
  sem_resposta: 'Sem resposta',
  perda_so_roteador: 'Perda só até o roteador',
  perda: 'Perda de pacotes',
  oscilacao: 'Oscilação (jitter)',
  dns_lento: 'DNS lento',
  dns_falhou: 'Site não encontrado no DNS',
  teste_falhou: 'Teste que falhou',
}

export type Avaliacao = { nivel: Nivel; achados: Achado[]; nota?: string }

/** perdaAteInternet: a menor perda entre os pings à internet, que também passam pelo roteador. */
export type Contexto = { conexao?: DadosConexao; wifi?: DadosWifiAtual; perdaAteInternet?: number }

// Propostas iniciais, a validar com técnicos de suporte.
export const LIMITES = {
  latenciaRoteadorMs: 50,
  sinalFracoDbm: -70,
  redesNoCanal: 8,
  perdaPct: 2,
  jitterMs: 30,
  dnsMs: 200,
}

export const NIVEIS: Record<Nivel, { texto: string; cor: string }> = {
  bom: { texto: 'Bom', cor: 'teal' },
  atencao: { texto: 'Atenção', cor: 'yellow' },
  problema: { texto: 'Problema', cor: 'red' },
  indisponivel: { texto: 'Não disponível', cor: 'gray' },
}

const ROTULOS: Record<TipoTeste, string> = {
  aparelho: 'Celular',
  conexao: 'Tipo de conexão',
  wifi_atual: 'Rede Wi-Fi',
  wifi_vizinhas: 'Redes Wi-Fi ao redor',
  latencia: 'Resposta da internet',
  traceroute: 'Caminho até a internet',
  dns: 'Servidor de nomes (DNS)',
  ip_publico: 'IP público',
  velocidade: 'Velocidade da internet',
}

// Ordem em que o app mede a latência; usada quando um resultado com erro não traz o alvo.
const LATENCIAS_DO_APP = ['Resposta do roteador', 'Resposta da internet (Google)', 'Resposta da internet (Cloudflare)']

// Ordem em que o app roda o diagnóstico: a lista que o banco entrega ao app, com a latência medida três vezes.
const ORDEM_DO_APP: TipoTeste[] = [
  'aparelho',
  'conexao',
  'wifi_atual',
  'wifi_vizinhas',
  'latencia',
  'latencia',
  'latencia',
  'traceroute',
  'dns',
  'ip_publico',
  'velocidade',
]

const NOMES_DOS_HOSTS: Record<string, string> = { '8.8.8.8': 'Google', '1.1.1.1': 'Cloudflare' }

const DESTINOS_NA_FRASE: Record<string, string> = { '8.8.8.8': 'o Google', '1.1.1.1': 'a Cloudflare' }

// Erros que não são problema de rede: o teste só não pôde rodar.
const ERROS: Record<string, { texto: string; indisponivel?: boolean }> = {
  sem_resposta: { texto: 'Sem resposta do servidor' },
  tempo_esgotado: { texto: 'O teste passou do tempo limite' },
  ping_falhou: { texto: 'O ping não pôde ser feito' },
  sem_gateway: { texto: 'O celular não encontrou o roteador' },
  sem_wifi: { texto: 'O celular não está conectado a um Wi-Fi' },
  varredura_falhou: { texto: 'A busca por redes ao redor falhou' },
  leitura_falhou: { texto: 'Não foi possível ler os dados do aparelho' },
  resposta_invalida: { texto: 'O servidor respondeu de forma inesperada' },
  download_falhou: { texto: 'O download não pôde ser medido' },
  upload_falhou: { texto: 'O upload não pôde ser medido' },
  falha_inesperada: { texto: 'O teste falhou de forma inesperada no app' },
  resultado_recusado: { texto: 'O resultado chegou num formato que o banco recusou' },
  sem_permissao: { texto: 'O cliente não permitiu o acesso à localização', indisponivel: true },
  localizacao_desligada: { texto: 'A localização do celular está desligada', indisponivel: true },
  recusado_rede_movel: { texto: 'O cliente pulou o teste por estar em dados móveis', indisponivel: true },
  limite_do_servidor: {
    texto: 'O servidor do teste limitou as medições desta rede por excesso de testes; não indica problema na internet do cliente',
    indisponivel: true,
  },
}

export function textoDoErro(codigo: string): string {
  return ERROS[codigo]?.texto ?? `O teste falhou (${codigo})`
}

export function rotulos(resultados: Resultado[]): string[] {
  let latencias = 0
  return resultados.map((resultado) => {
    if (resultado.tipo !== 'latencia') return ROTULOS[resultado.tipo] ?? resultado.tipo
    const posicao = latencias++
    const dados = resultado.dados as DadosLatencia | null
    if (dados?.alvo === 'gateway' || resultado.erro?.codigo === 'sem_gateway') return LATENCIAS_DO_APP[0]
    if (dados?.host) return `Resposta da internet (${NOMES_DOS_HOSTS[dados.host] ?? dados.host})`
    return LATENCIAS_DO_APP[posicao] ?? ROTULOS.latencia
  })
}

/** Nomes dos testes que o app ainda vai enviar, na ordem em que vão chegar. */
export function aindaFaltam(resultados: Resultado[]): string[] {
  const chegaram = new Map<TipoTeste, number>()
  for (const resultado of resultados) chegaram.set(resultado.tipo, (chegaram.get(resultado.tipo) ?? 0) + 1)
  const vistos = new Map<TipoTeste, number>()
  const faltam: string[] = []
  for (const tipo of ORDEM_DO_APP) {
    const posicao = vistos.get(tipo) ?? 0
    vistos.set(tipo, posicao + 1)
    if (posicao < (chegaram.get(tipo) ?? 0)) continue
    faltam.push(tipo === 'latencia' ? LATENCIAS_DO_APP[posicao] : ROTULOS[tipo])
  }
  return faltam
}

export function contextoDe(resultados: Resultado[]): Contexto {
  const dadosDe = (tipo: TipoTeste) => resultados.find((resultado) => resultado.tipo === tipo && resultado.dados)?.dados
  const perdas = resultados
    .map((resultado) => (resultado.tipo === 'latencia' ? (resultado.dados as DadosLatencia | null) : null))
    .filter((dados) => dados?.alvo === 'internet' && dados.perda_pct !== undefined)
    .map((dados) => dados!.perda_pct!)
  return {
    conexao: dadosDe('conexao') as DadosConexao | undefined,
    wifi: dadosDe('wifi_atual') as DadosWifiAtual | undefined,
    perdaAteInternet: perdas.length ? Math.min(...perdas) : undefined,
  }
}

export function avaliar(resultado: Resultado, contexto: Contexto): Avaliacao {
  if (resultado.status === 'nao_suportado') return { nivel: 'indisponivel', achados: [], nota: 'Não disponível neste aparelho' }

  const achados: Achado[] = []
  let nota = notaDe(resultado)
  const codigo = resultado.erro?.codigo
  if (codigo) {
    const tipoConexao = contexto.conexao?.tipo_conexao
    const foraDoWifi = tipoConexao !== undefined && tipoConexao !== 'wifi' && (codigo === 'sem_wifi' || codigo === 'sem_gateway')
    if (foraDoWifi || ERROS[codigo]?.indisponivel) {
      const motivo = foraDoWifi ? 'O celular não está no Wi-Fi' : textoDoErro(codigo)
      if (resultado.status === 'erro') return { nivel: 'indisponivel', achados: [], nota: motivo }
      nota = motivo
    } else {
      achados.push({ nivel: 'problema', mensagem: textoDoErro(codigo), regra: 'teste_falhou' })
    }
  }
  if (resultado.dados) achados.push(...regras(resultado, contexto))

  const nivel = achados.some((achado) => achado.nivel === 'problema') ? 'problema' : achados.length ? 'atencao' : 'bom'
  return { nivel, achados, nota }
}

function regras(resultado: Resultado, contexto: Contexto): Achado[] {
  const achados: Achado[] = []
  const atencao = (regra: Regra, mensagem: string) => achados.push({ nivel: 'atencao', mensagem, regra })
  const problema = (regra: Regra, mensagem: string) => achados.push({ nivel: 'problema', mensagem, regra })

  switch (resultado.tipo) {
    case 'conexao': {
      const dados = resultado.dados as DadosConexao
      if (dados.tipo_conexao === 'movel') {
        atencao('dados_moveis', 'Conectado em dados móveis: o diagnóstico de Wi-Fi não se aplica. Peça para o cliente conectar no Wi-Fi.')
      }
      if (dados.vpn_ativa) atencao('vpn', 'VPN ligada: os testes passam pela VPN e podem não mostrar a rede do provedor.')
      break
    }
    case 'wifi_atual': {
      const dados = resultado.dados as DadosWifiAtual
      if (dados.rssi_dbm !== undefined && dados.rssi_dbm < LIMITES.sinalFracoDbm) {
        atencao('sinal_fraco', `Sinal fraco (${dados.rssi_dbm} dBm): aparelho longe do roteador ou com obstáculos.`)
      }
      if (dados.faixa === '2.4' && dados.suporta_5ghz) {
        atencao('faixa_lenta', 'Celular na faixa de 2,4 GHz, a mais lenta, embora aceite 5 GHz: pode ser migrado para a rede 5 GHz.')
      }
      break
    }
    case 'wifi_vizinhas': {
      const { canal, faixa } = contexto.wifi ?? {}
      const redes = (resultado.dados as DadosWifiVizinhas).redes ?? []
      if (canal === undefined || faixa === undefined) break
      const noCanal = redes.filter((rede) => rede.faixa === faixa && (faixa === '2.4' ? Math.abs(rede.canal - canal) <= 4 : rede.canal === canal))
      if (noCanal.length >= LIMITES.redesNoCanal) {
        const onde = faixa === '2.4' ? 'no mesmo canal ou em canais sobrepostos' : 'no mesmo canal'
        atencao('canal_congestionado', `Canal ${canal} congestionado: ${noCanal.length} redes vizinhas ${onde}. Recomenda-se trocar o canal no roteador.`)
      }
      break
    }
    case 'latencia': {
      const dados = resultado.dados as DadosLatencia
      const ate = dados.alvo === 'gateway' ? 'o roteador' : dados.host ? (DESTINOS_NA_FRASE[dados.host] ?? dados.host) : 'a internet'
      const media = dados.rtt_ms?.media
      const jitter = dados.rtt_ms?.jitter
      if (dados.alvo === 'gateway' && media !== undefined && media > LIMITES.latenciaRoteadorMs) {
        atencao('latencia_local', `Latência alta na rede local (${numero(media, 'ms')}): possível interferência no Wi-Fi ou roteador sobrecarregado.`)
      }
      if (dados.recebidos === 0) problema('sem_resposta', `Sem resposta de ${ate}: todos os pacotes se perderam.`)
      else if (dados.perda_pct !== undefined && dados.perda_pct > LIMITES.perdaPct) {
        if (dados.alvo === 'gateway' && contexto.perdaAteInternet === 0) {
          atencao(
            'perda_so_roteador',
            `Perda de ${numero(dados.perda_pct)}% dos pacotes até o roteador, mas nenhuma até a internet, que passa por ele: ` +
              'o roteador provavelmente responde ao ping com prioridade baixa.',
          )
        } else problema('perda', `Perda de ${numero(dados.perda_pct)}% dos pacotes até ${ate}: conexão instável.`)
      }
      if (jitter !== undefined && jitter > LIMITES.jitterMs) {
        atencao('oscilacao', `Oscilação de ${numero(jitter, 'ms')} até ${ate}: chamadas e jogos podem travar.`)
      }
      break
    }
    case 'dns': {
      const dados = resultado.dados as DadosDns
      if (dados.tempo_medio_ms !== undefined && dados.tempo_medio_ms > LIMITES.dnsMs) {
        atencao('dns_lento', `Resolução de nomes lenta (${numero(dados.tempo_medio_ms, 'ms')}): os sites demoram para começar a abrir.`)
      }
      const falhas = (dados.consultas ?? []).filter((consulta) => !consulta.sucesso).map((consulta) => consulta.dominio)
      if (falhas.length) atencao('dns_falhou', `Não conseguiu encontrar ${falhas.join(', ')}.`)
      break
    }
    case 'velocidade': {
      const dados = resultado.dados as DadosVelocidade
      if (dados.jitter_ms !== undefined && dados.jitter_ms > LIMITES.jitterMs) {
        atencao('oscilacao', `Oscilação de ${numero(dados.jitter_ms, 'ms')} durante o teste de velocidade: chamadas e jogos podem travar.`)
      }
      break
    }
  }
  return achados
}

function notaDe(resultado: Resultado): string | undefined {
  if (!resultado.dados) return undefined
  if (resultado.tipo === 'wifi_atual' && (resultado.dados as DadosWifiAtual).permissao_localizacao === 'negada') {
    return 'Sem o nome da rede: o cliente não permitiu a localização'
  }
  if (resultado.tipo === 'velocidade' && (resultado.dados as DadosVelocidade).rede_movel_confirmada) {
    return 'Medido em dados móveis, com a confirmação do cliente'
  }
  if (resultado.tipo === 'traceroute' && (resultado.dados as DadosTraceroute).chegou === false) {
    return 'O caminho não chegou ao destino; alguns roteadores não respondem a esse teste'
  }
  return undefined
}
