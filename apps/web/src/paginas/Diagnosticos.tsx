// Diagnósticos de todos os clientes: os em andamento, ao vivo, e o histórico do período escolhido, com a velocidade medida.

import { Alert, Anchor, Badge, Center, Group, Loader, Paper, SegmentedControl, Stack, Text, Title } from '@mantine/core'
import { useCallback, useRef, useState, type ReactNode } from 'react'
import { Link, useSearchParams } from 'react-router'
import BotaoVoltar from '../componentes/BotaoVoltar'
import { IconeSeta } from '../componentes/Icones'
import { LIMITE_LISTA, buscarDiagnosticos, useDiagnosticosAoVivo, type ItemDiagnostico } from '../lib/diagnosticos'
import { numero, quando } from '../lib/formato'
import { ATIVAS, STATUS } from '../lib/sessoes'

const PERIODOS = [
  { value: 'hoje', label: 'Hoje', dias: 1, vazio: 'Nenhum diagnóstico feito hoje.' },
  { value: '7', label: '7 dias', dias: 7, vazio: 'Nenhum diagnóstico nos últimos 7 dias.' },
  { value: '30', label: '30 dias', dias: 30, vazio: 'Nenhum diagnóstico nos últimos 30 dias.' },
]

type Periodo = (typeof PERIODOS)[number]

function inicioDoPeriodo(dias: number): Date {
  const inicio = new Date()
  inicio.setHours(0, 0, 0, 0)
  inicio.setDate(inicio.getDate() - (dias - 1))
  return inicio
}

export default function Diagnosticos() {
  const [parametros, setParametros] = useSearchParams()
  const periodo = PERIODOS.find((opcao) => opcao.value === parametros.get('periodo')) ?? PERIODOS[0]
  const [lista, setLista] = useState<{ periodo: string; itens: ItemDiagnostico[] } | null>(null)
  const [erro, setErro] = useState<string | null>(null)
  const ultimoPedido = useRef(0)

  const carregar = useCallback(async (opcao: Periodo) => {
    const pedido = ++ultimoPedido.current
    try {
      const itens = await buscarDiagnosticos(inicioDoPeriodo(opcao.dias))
      if (pedido !== ultimoPedido.current) return
      setLista({ periodo: opcao.value, itens })
      setErro(null)
    } catch (falha) {
      if (pedido !== ultimoPedido.current) return
      setErro((falha as Error).message)
      setLista((atual) => atual ?? { periodo: opcao.value, itens: [] })
    }
  }, [])

  useDiagnosticosAoVivo(() => carregar(periodo))

  function escolher(valor: string) {
    setParametros(valor === 'hoje' ? {} : { periodo: valor }, { replace: true })
    void carregar(PERIODOS.find((opcao) => opcao.value === valor) ?? PERIODOS[0])
  }

  const todos = lista?.itens ?? []
  const emAndamento = todos.filter((item) => ATIVAS.includes(item.status))
  const historico = todos.filter((item) => !ATIVAS.includes(item.status))

  return (
    <Stack gap="lg">
      <Group gap={8}>
        <BotaoVoltar acima="/" />
        <Anchor component={Link} to="/" fw={600} size="sm" ml={4}>
          Início
        </Anchor>
        <Text c="dimmed" size="sm">
          / Diagnósticos
        </Text>
      </Group>

      <Title order={1} fz={32}>
        Diagnósticos
      </Title>

      {erro && <Alert color="red">{erro}</Alert>}

      {lista === null ? (
        <Center py="xl">
          <Loader />
        </Center>
      ) : (
        <>
          <Secao titulo="Em andamento">
            <Lista itens={emAndamento} vazio="Nenhum atendimento em andamento agora." />
          </Secao>
          <Secao
            titulo="Histórico"
            carregando={lista.periodo !== periodo.value}
            acao={
              <SegmentedControl
                aria-label="Período do histórico"
                radius="xl"
                data={PERIODOS.map(({ value, label }) => ({ value, label }))}
                value={periodo.value}
                onChange={escolher}
              />
            }
          >
            <Lista itens={historico} vazio={periodo.vazio} />
          </Secao>
          {todos.length === LIMITE_LISTA && (
            <Text size="sm" c="dimmed">
              Mostrando os {LIMITE_LISTA} diagnósticos mais recentes do período.
            </Text>
          )}
        </>
      )}
    </Stack>
  )
}

type PropsSecao = { titulo: string; acao?: ReactNode; carregando?: boolean; children: ReactNode }

function Secao({ titulo, acao, carregando = false, children }: PropsSecao) {
  return (
    <Stack gap="sm">
      <Group justify="space-between" gap="sm">
        <Group gap="sm">
          <Title order={2} fz={20}>
            {titulo}
          </Title>
          {carregando && <Loader size="sm" />}
        </Group>
        {acao}
      </Group>
      {children}
    </Stack>
  )
}

function Lista({ itens, vazio }: { itens: ItemDiagnostico[]; vazio: string }) {
  if (itens.length === 0) {
    return (
      <Paper p="lg">
        <Text c="dimmed" size="sm">
          {vazio}
        </Text>
      </Paper>
    )
  }
  return (
    <Stack gap={10}>
      {itens.map((item) => (
        <Linha key={item.id} item={item} />
      ))}
    </Stack>
  )
}

function Linha({ item }: { item: ItemDiagnostico }) {
  const status = STATUS[item.status]
  const comResultados = item.iniciado_em !== null
  const destino = comResultados || !item.cliente ? `/diagnosticos/${item.id}` : `/clientes/${item.cliente.id}`
  const velocidade = item.velocidade
  return (
    <Link to={destino} className="acs-cartao-lista">
      <Text fw={700} style={{ flex: '0 0 130px' }}>
        {quando(item.criado_em)}
      </Text>
      <Text fw={600} style={{ flex: '1 1 200px' }}>
        {item.cliente?.nome ?? 'Cliente excluído'}
      </Text>
      {velocidade && (
        <Text size="sm" c="dimmed">
          Download {numero(velocidade.download_mbps, 'Mbps')} · Upload {numero(velocidade.upload_mbps, 'Mbps')}
        </Text>
      )}
      <Badge color={status.cor} variant="light">
        {status.curto}
      </Badge>
      <Text c="dimmed" component="span" style={{ display: 'flex' }}>
        <IconeSeta tamanho={18} />
      </Text>
    </Link>
  )
}
