// Diagnóstico de um cliente: os resultados chegam ao vivo, cada teste num cartão com o nível e, no topo, o resumo e os pontos de atenção.

import { Alert, Anchor, Badge, Center, Group, Loader, SimpleGrid, Stack, Text, Title } from '@mantine/core'
import { useEffect, useState } from 'react'
import { Link, useParams } from 'react-router'
import Barra from '../componentes/Barra'
import BotaoVoltar from '../componentes/BotaoVoltar'
import CartaoPendente from '../componentes/CartaoPendente'
import CartaoResultado from '../componentes/CartaoResultado'
import {
  buscarDiagnostico,
  buscarResultados,
  useDiagnosticoAoVivo,
  type DadosLatencia,
  type DadosVelocidade,
  type DadosWifiAtual,
  type Diagnostico as Sessao,
  type Resultado,
} from '../lib/diagnosticos'
import { numero, quando } from '../lib/formato'
import { aindaFaltam, avaliar, contextoDe, rotulos, type Achado, type Avaliacao } from '../lib/interpretacao'
import { STATUS, descreverAparelho } from '../lib/sessoes'

export default function Diagnostico() {
  const { id = '' } = useParams()
  const [sessao, setSessao] = useState<Sessao | null>(null)
  const [resultados, setResultados] = useState<Resultado[]>([])
  const [carregando, setCarregando] = useState(true)
  const [erro, setErro] = useState<string | null>(null)
  const [versao, setVersao] = useState(0)

  useEffect(() => {
    let atual = true
    Promise.all([buscarDiagnostico(id), buscarResultados(id)])
      .then(([encontrada, lista]) => {
        if (!atual) return
        setErro(null)
        setSessao(encontrada)
        setResultados(lista)
      })
      .catch((falha: Error) => {
        if (atual) setErro(falha.message)
      })
      .finally(() => {
        if (atual) setCarregando(false)
      })
    return () => {
      atual = false
    }
  }, [id, versao])

  useDiagnosticoAoVivo(id, () => setVersao((atual) => atual + 1))

  if (carregando) {
    return (
      <Center py="xl">
        <Loader />
      </Center>
    )
  }

  const caminho = (
    <Group gap={8}>
      <BotaoVoltar acima={sessao?.cliente ? `/clientes/${sessao.cliente.id}` : '/clientes'} />
      <Anchor component={Link} to="/clientes" fw={600} size="sm" ml={4}>
        Clientes
      </Anchor>
      {sessao?.cliente && (
        <>
          <Text c="dimmed" size="sm">
            /
          </Text>
          <Anchor component={Link} to={`/clientes/${sessao.cliente.id}`} fw={600} size="sm">
            {sessao.cliente.nome}
          </Anchor>
        </>
      )}
      <Text c="dimmed" size="sm">
        / Diagnóstico
      </Text>
    </Group>
  )

  if (erro || !sessao) {
    return (
      <Stack>
        {caminho}
        <Alert color={erro ? 'red' : 'yellow'}>{erro ?? 'Diagnóstico não encontrado. Ele pode ter sido apagado.'}</Alert>
      </Stack>
    )
  }

  const nomes = rotulos(resultados)
  const contexto = contextoDe(resultados)
  const avaliacoes = resultados.map((resultado) => avaliar(resultado, contexto))
  const status = STATUS[sessao.status]
  const pendentes = sessao.status === 'em_execucao' ? aindaFaltam(resultados) : []

  return (
    <Stack gap="lg">
      {caminho}

      <Group justify="space-between" align="flex-start">
        <Stack gap={4}>
          <Title order={1} fz={30}>
            Diagnóstico de {quando(sessao.iniciado_em ?? sessao.criado_em).replace('Hoje', 'hoje')}
          </Title>
          {sessao.aparelho && (
            <Text c="dimmed" size="sm">
              Celular: {descreverAparelho(sessao.aparelho)}
            </Text>
          )}
        </Stack>
        <Badge color={status.cor} variant="light">
          {status.curto}
        </Badge>
      </Group>

      {sessao.status === 'em_execucao' && (
        <Alert color="oceano" icon={<Loader size={16} color="oceano" />}>
          O app está testando a conexão do cliente. Cada resultado aparece aqui assim que o teste termina.
        </Alert>
      )}
      {(sessao.status === 'aguardando' || sessao.status === 'conectado') && (
        <Alert color="oceano">O cliente ainda não tocou em Iniciar no app. Os resultados aparecem aqui assim que ele começar.</Alert>
      )}
      {sessao.status === 'interrompido' && <Alert color="orange">{status.texto}. Os resultados abaixo são os que chegaram.</Alert>}

      {resultados.length > 0 && (
        <Resumo
          resultados={resultados}
          nomes={nomes}
          avaliacoes={avaliacoes}
          terminou={sessao.status === 'concluido' || sessao.status === 'interrompido'}
        />
      )}

      <SimpleGrid cols={{ base: 1, lg: 2 }} spacing="md">
        {resultados.map((resultado, indice) => (
          <CartaoResultado
            key={resultado.id}
            resultado={resultado}
            rotulo={nomes[indice]}
            avaliacao={avaliacoes[indice]}
            contexto={contexto}
          />
        ))}
        {pendentes.map((rotulo, indice) => (
          <CartaoPendente key={`pendente-${rotulo}`} rotulo={rotulo} emAndamento={indice === 0} />
        ))}
      </SimpleGrid>
    </Stack>
  )
}

type PropsResumo = { resultados: Resultado[]; nomes: string[]; avaliacoes: Avaliacao[]; terminou: boolean }

function Resumo({ resultados, nomes, avaliacoes, terminou }: PropsResumo) {
  const dadosDe = <T,>(tipo: Resultado['tipo']) => resultados.find((resultado) => resultado.tipo === tipo)?.dados as T | undefined
  const velocidade = dadosDe<DadosVelocidade>('velocidade')
  const wifi = dadosDe<DadosWifiAtual>('wifi_atual')
  const latencias = resultados
    .map((resultado, indice) => ({ nome: nomes[indice], media: (resultado.dados as DadosLatencia | null)?.rtt_ms?.media }))
    .filter((latencia): latencia is { nome: string; media: number } => temValor(latencia.media))
  const google = resultados.find((resultado) => resultado.tipo === 'latencia' && (resultado.dados as DadosLatencia | null)?.host === '8.8.8.8')
  const maiorLatencia = Math.max(0, ...latencias.map((latencia) => latencia.media))

  const achados: (Achado & { teste: string })[] = avaliacoes
    .flatMap((avaliacao, indice) => avaliacao.achados.map((achado) => ({ ...achado, teste: nomes[indice] })))
    .sort((a, b) => (a.nivel === b.nivel ? 0 : a.nivel === 'problema' ? -1 : 1))

  return (
    <section className="acs-cartao" aria-label="Resumo">
      <Stack gap="lg">
        <Title order={2} fz={20}>
          Resumo
        </Title>
        <SimpleGrid cols={{ base: 2, sm: 4 }} spacing="md">
          <Numero rotulo="Download" valor={numero(velocidade?.download_mbps, 'Mbps')} />
          <Numero rotulo="Upload" valor={numero(velocidade?.upload_mbps, 'Mbps')} />
          <Numero rotulo="Sinal do Wi-Fi" valor={numero(wifi?.rssi_dbm, 'dBm')} />
          <Numero rotulo="Latência até o Google" valor={numero((google?.dados as DadosLatencia | null)?.rtt_ms?.media, 'ms')} />
        </SimpleGrid>

        {latencias.length > 0 && (
          <Stack gap={10}>
            <Text fw={700}>Tempo de resposta (média)</Text>
            {latencias.map((latencia) => (
              <Barra
                key={latencia.nome}
                rotulo={latencia.nome}
                valor={latencia.media}
                maximo={maiorLatencia}
                texto={numero(latencia.media, 'ms')}
              />
            ))}
          </Stack>
        )}

        <Stack gap={8}>
          <Text fw={700}>Pontos de atenção</Text>
          {achados.length === 0 ? (
            <Text size="sm" c="dimmed">
              {terminou
                ? 'Nenhum ponto de atenção pelas regras automáticas.'
                : 'Nenhum ponto de atenção até agora. A lista atualiza conforme os testes chegam.'}
            </Text>
          ) : (
            achados.map((achado) => (
              <Group key={`${achado.teste}-${achado.mensagem}`} gap="sm" wrap="nowrap" align="flex-start">
                <Badge color={achado.nivel === 'problema' ? 'red' : 'yellow'} variant="light" style={{ flexShrink: 0 }}>
                  {achado.nivel === 'problema' ? 'Problema' : 'Atenção'}
                </Badge>
                <Text size="sm">
                  <Text span fw={700} size="sm">
                    {achado.teste}:
                  </Text>{' '}
                  {achado.mensagem}
                </Text>
              </Group>
            ))
          )}
        </Stack>
      </Stack>
    </section>
  )
}

function temValor(valor: number | undefined): valor is number {
  return valor !== undefined
}

function Numero({ rotulo, valor }: { rotulo: string; valor: string }) {
  return (
    <Stack gap={2}>
      <Text size="sm" c="dimmed">
        {rotulo}
      </Text>
      <Text fz={24} fw={800} lh={1.2}>
        {valor}
      </Text>
    </Stack>
  )
}
