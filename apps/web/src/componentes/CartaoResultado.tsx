// Cartão de um teste no diagnóstico: nome, nível (verde, amarelo, vermelho ou cinza), os dados medidos e as mensagens ao operador.

import { Badge, Group, Stack, Table, Text, Title } from '@mantine/core'
import type { ReactNode } from 'react'
import type {
  DadosAparelho,
  DadosConexao,
  DadosDns,
  DadosIpPublico,
  DadosLatencia,
  DadosTraceroute,
  DadosVelocidade,
  DadosWifiAtual,
  DadosWifiVizinhas,
  Faixa,
  Resultado,
} from '../lib/diagnosticos'
import { megabytes, numero } from '../lib/formato'
import { NIVEIS, type Avaliacao, type Contexto } from '../lib/interpretacao'
import Barra from './Barra'

type Props = { resultado: Resultado; rotulo: string; avaliacao: Avaliacao; contexto: Contexto }

export default function CartaoResultado({ resultado, rotulo, avaliacao, contexto }: Props) {
  const nivel = NIVEIS[avaliacao.nivel]
  return (
    <section className="acs-cartao" aria-label={rotulo}>
      <Stack gap="md">
        <Group justify="space-between" gap="xs" wrap="nowrap" align="flex-start">
          <Title order={3} fz={17}>
            {rotulo}
          </Title>
          <Badge color={nivel.cor} variant="light" style={{ flexShrink: 0 }}>
            {nivel.texto}
          </Badge>
        </Group>
        {resultado.dados && <Detalhes resultado={resultado} contexto={contexto} />}
        {avaliacao.nota && (
          <Text size="sm" c="dimmed">
            {avaliacao.nota}
          </Text>
        )}
        {avaliacao.achados.map((achado) => (
          <Text
            key={achado.mensagem}
            size="sm"
            fw={600}
            style={{ color: `var(--mantine-color-${achado.nivel === 'problema' ? 'red' : 'yellow'}-text)` }}
          >
            {achado.mensagem}
          </Text>
        ))}
      </Stack>
    </section>
  )
}

const CONEXOES: Record<string, string> = {
  wifi: 'Wi-Fi',
  movel: 'Dados móveis',
  ethernet: 'Cabo de rede',
  nenhuma: 'Sem conexão',
  outra: 'Outra',
}

function faixa(valor: Faixa): string {
  return `${valor === '2.4' ? '2,4' : valor} GHz`
}

function simNao(valor: boolean | undefined): string | undefined {
  return valor === undefined ? undefined : valor ? 'Sim' : 'Não'
}

function qualidadeDoSinal(dbm: number): string {
  if (dbm >= -50) return 'excelente'
  if (dbm >= -60) return 'bom'
  if (dbm >= -70) return 'razoável'
  return 'fraco'
}

function Campo({ rotulo, valor }: { rotulo: string; valor: ReactNode }) {
  const ausente = valor === undefined || valor === null || valor === '' || valor === false
  return (
    <Group justify="space-between" gap="md" wrap="nowrap" align="flex-start">
      <Text size="sm" c="dimmed" style={{ flexShrink: 0 }}>
        {rotulo}
      </Text>
      <Text size="sm" fw={ausente ? 400 : 600} c={ausente ? 'dimmed' : undefined} ta="right" style={{ overflowWrap: 'anywhere' }}>
        {ausente ? 'não disponível neste aparelho' : valor}
      </Text>
    </Group>
  )
}

function Detalhes({ resultado, contexto }: { resultado: Resultado; contexto: Contexto }) {
  const dados = resultado.dados ?? {}
  switch (resultado.tipo) {
    case 'aparelho': {
      const aparelho = dados as DadosAparelho
      const sistema = aparelho.sistema === 'android' ? 'Android' : aparelho.sistema === 'ios' ? 'iOS' : aparelho.sistema
      return (
        <Stack gap={8}>
          <Campo rotulo="Modelo" valor={[aparelho.fabricante, aparelho.modelo].filter(Boolean).join(' ')} />
          <Campo rotulo="Sistema" valor={[sistema, aparelho.versao_sistema].filter(Boolean).join(' ')} />
          <Campo rotulo="Versão do app" valor={aparelho.versao_app} />
        </Stack>
      )
    }
    case 'conexao': {
      const conexao = dados as DadosConexao
      return (
        <Stack gap={8}>
          <Campo rotulo="Conexão" valor={conexao.tipo_conexao && CONEXOES[conexao.tipo_conexao]} />
          <Campo rotulo="VPN" valor={conexao.vpn_ativa === undefined ? undefined : conexao.vpn_ativa ? 'Ligada' : 'Desligada'} />
        </Stack>
      )
    }
    case 'wifi_atual':
      return <WifiAtual dados={dados as DadosWifiAtual} />
    case 'wifi_vizinhas':
      return <WifiVizinhas dados={dados as DadosWifiVizinhas} contexto={contexto} />
    case 'latencia':
      return <Latencia dados={dados as DadosLatencia} />
    case 'traceroute':
      return <Traceroute dados={dados as DadosTraceroute} />
    case 'dns': {
      const dns = dados as DadosDns
      return (
        <Stack gap={8}>
          <Campo rotulo="Tempo médio" valor={dns.tempo_medio_ms !== undefined && numero(dns.tempo_medio_ms, 'ms')} />
          {(dns.consultas ?? []).map((consulta) => (
            <Campo
              key={consulta.dominio}
              rotulo={consulta.dominio}
              valor={consulta.sucesso ? numero(consulta.tempo_ms, 'ms') : 'não encontrou'}
            />
          ))}
        </Stack>
      )
    }
    case 'ip_publico': {
      const ip = dados as DadosIpPublico
      return (
        <Stack gap={8}>
          <Campo rotulo="Endereço" valor={ip.ip} />
          <Campo rotulo="Versão" valor={ip.versao_ip && `IPv${ip.versao_ip}`} />
          <Campo rotulo="País" valor={ip.pais} />
          <Campo rotulo="Servidor da Cloudflare" valor={ip.colo} />
        </Stack>
      )
    }
    case 'velocidade':
      return <Velocidade dados={dados as DadosVelocidade} />
    default:
      return null
  }
}

function WifiAtual({ dados }: { dados: DadosWifiAtual }) {
  return (
    <Stack gap={8}>
      <Campo rotulo="Rede" valor={dados.ssid} />
      <Campo rotulo="Faixa e canal" valor={dados.faixa && [faixa(dados.faixa), dados.canal && `canal ${dados.canal}`].filter(Boolean).join(', ')} />
      <Campo rotulo="Sinal" valor={dados.rssi_dbm !== undefined && `${dados.rssi_dbm} dBm (${qualidadeDoSinal(dados.rssi_dbm)})`} />
      <Campo rotulo="Velocidade do link" valor={dados.link_mbps !== undefined && numero(dados.link_mbps, 'Mbps')} />
      <Campo rotulo="Aceita 5 GHz" valor={simNao(dados.suporta_5ghz)} />
      <Campo rotulo="IP no Wi-Fi" valor={dados.ip_local} />
      <Campo rotulo="Roteador" valor={dados.gateway} />
      <Campo rotulo="Identificador do roteador" valor={dados.bssid} />
    </Stack>
  )
}

function WifiVizinhas({ dados, contexto }: { dados: DadosWifiVizinhas; contexto: Contexto }) {
  const redes = dados.redes ?? []
  const faixas = [...new Set(redes.map((rede) => rede.faixa))].sort()
  const faixaDoGrafico = contexto.wifi?.faixa ?? faixas[0]
  const porCanal = new Map<number, number>()
  for (const rede of redes) {
    if (rede.faixa === faixaDoGrafico) porCanal.set(rede.canal, (porCanal.get(rede.canal) ?? 0) + 1)
  }
  const canais = [...porCanal.entries()].sort(([a], [b]) => a - b)
  const maximo = Math.max(0, ...porCanal.values())
  return (
    <Stack gap={8}>
      <Campo rotulo="Redes encontradas" valor={String(redes.length)} />
      {faixas.map((valor) => (
        <Campo key={valor} rotulo={faixa(valor)} valor={`${redes.filter((rede) => rede.faixa === valor).length} redes`} />
      ))}
      {canais.length > 0 && faixaDoGrafico && (
        <Stack gap={10} mt={6}>
          <Text size="sm" fw={700}>
            Redes por canal em {faixa(faixaDoGrafico)}
          </Text>
          {canais.map(([canal, quantidade]) => {
            const doCliente = contexto.wifi?.faixa === faixaDoGrafico && contexto.wifi.canal === canal
            return (
              <Barra
                key={canal}
                rotulo={`Canal ${canal}${doCliente ? ' (o do cliente)' : ''}`}
                valor={quantidade}
                maximo={maximo}
                texto={String(quantidade)}
                destaque={doCliente}
              />
            )
          })}
        </Stack>
      )}
    </Stack>
  )
}

function Latencia({ dados }: { dados: DadosLatencia }) {
  const rtt = dados.rtt_ms
  const semResposta = dados.recebidos === 0
  return (
    <Stack gap={8}>
      <Campo rotulo="Destino" valor={dados.alvo === 'gateway' ? `Roteador (${dados.host})` : dados.host} />
      <Campo rotulo="Média" valor={semResposta ? 'sem resposta' : rtt?.media !== undefined && numero(rtt.media, 'ms')} />
      <Campo
        rotulo="Mínima e máxima"
        valor={semResposta ? 'sem resposta' : rtt?.min !== undefined && rtt.max !== undefined && `${numero(rtt.min)} a ${numero(rtt.max, 'ms')}`}
      />
      <Campo rotulo="Variação (jitter)" valor={semResposta ? 'sem resposta' : rtt?.jitter !== undefined && numero(rtt.jitter, 'ms')} />
      <Campo
        rotulo="Pacotes perdidos"
        valor={dados.perda_pct !== undefined && `${numero(dados.perda_pct)}% (voltaram ${dados.recebidos} de ${dados.enviados})`}
      />
    </Stack>
  )
}

function Traceroute({ dados }: { dados: DadosTraceroute }) {
  const saltos = dados.saltos ?? []
  return (
    <Stack gap={8}>
      <Campo rotulo="Destino" valor={dados.destino} />
      <Campo rotulo="Chegou ao destino" valor={simNao(dados.chegou)} />
      {saltos.length > 0 && (
        <Table fz="sm" verticalSpacing={4} mt={4}>
          <Table.Thead>
            <Table.Tr>
              <Table.Th>Salto</Table.Th>
              <Table.Th>Endereço</Table.Th>
              <Table.Th ta="right">Tempo</Table.Th>
            </Table.Tr>
          </Table.Thead>
          <Table.Tbody>
            {saltos.map((salto) => (
              <Table.Tr key={salto.salto}>
                <Table.Td>{salto.salto}</Table.Td>
                <Table.Td c={salto.ip ? undefined : 'dimmed'} style={{ overflowWrap: 'anywhere' }}>
                  {salto.ip ?? 'não respondeu'}
                </Table.Td>
                <Table.Td ta="right">{numero(salto.rtt_ms, 'ms')}</Table.Td>
              </Table.Tr>
            ))}
          </Table.Tbody>
        </Table>
      )}
    </Stack>
  )
}

function Velocidade({ dados }: { dados: DadosVelocidade }) {
  const maximo = Math.max(dados.download_mbps ?? 0, dados.upload_mbps ?? 0)
  const usados =
    dados.bytes_baixados === undefined && dados.bytes_enviados === undefined
      ? undefined
      : (dados.bytes_baixados ?? 0) + (dados.bytes_enviados ?? 0)
  return (
    <Stack gap={8}>
      <Stack gap={10} mb={4}>
        {dados.download_mbps !== undefined && (
          <Barra rotulo="Download" valor={dados.download_mbps} maximo={maximo} texto={numero(dados.download_mbps, 'Mbps')} destaque />
        )}
        {dados.upload_mbps !== undefined && (
          <Barra rotulo="Upload" valor={dados.upload_mbps} maximo={maximo} texto={numero(dados.upload_mbps, 'Mbps')} />
        )}
      </Stack>
      <Campo rotulo="Latência até o servidor" valor={dados.latencia_ms !== undefined && numero(dados.latencia_ms, 'ms')} />
      <Campo rotulo="Variação (jitter)" valor={dados.jitter_ms !== undefined && numero(dados.jitter_ms, 'ms')} />
      <Campo rotulo="Dados usados no teste" valor={usados !== undefined && megabytes(usados)} />
      <Campo rotulo="Servidor" valor={dados.servidor} />
    </Stack>
  )
}
