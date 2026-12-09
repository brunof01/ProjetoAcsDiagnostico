// Diagnósticos de todos os clientes ou de um só: os em andamento, ao vivo, e o histórico do período escolhido no Filtro, com a velocidade medida.

import { Alert, Anchor, Badge, Center, Group, Loader, Paper, Stack, Text, Title } from '@mantine/core'
import { useEffect, useRef, useState, type ReactNode } from 'react'
import { Link } from 'react-router'
import BotaoVoltar from '../componentes/BotaoVoltar'
import Filtro from '../componentes/Filtro'
import { useFiltro } from '../componentes/useFiltro'
import { IconeSeta } from '../componentes/Icones'
import { LIMITE_LISTA, buscarDiagnosticos, useDiagnosticosAoVivo, type ItemDiagnostico } from '../lib/diagnosticos'
import { listarClientesDoFiltro, type OpcaoCliente } from '../lib/dashboard'
import { numero, quando } from '../lib/formato'
import { nomeDoPeriodo, noPeriodo } from '../lib/periodo'
import { ATIVAS, STATUS } from '../lib/sessoes'

const PERIODO_PADRAO = 'hoje'

export default function Diagnosticos() {
  const filtro = useFiltro(PERIODO_PADRAO)
  const { periodo, clienteId, chave } = filtro
  const [clientes, setClientes] = useState<OpcaoCliente[]>([])
  const [lista, setLista] = useState<{ chave: string; itens: ItemDiagnostico[] } | null>(null)
  const [erro, setErro] = useState<string | null>(null)
  const [versao, setVersao] = useState(0)
  const ultimoPedido = useRef(0)

  useEffect(() => {
    listarClientesDoFiltro()
      .then(setClientes)
      .catch(() => setClientes([]))
  }, [])

  useEffect(() => {
    const pedido = ++ultimoPedido.current
    buscarDiagnosticos(periodo, clienteId)
      .then((itens) => {
        if (pedido !== ultimoPedido.current) return
        setLista({ chave, itens })
        setErro(null)
      })
      .catch((falha: Error) => {
        if (pedido !== ultimoPedido.current) return
        setErro(falha.message)
        setLista((atual) => atual ?? { chave, itens: [] })
      })
  }, [periodo, clienteId, chave, versao])

  useDiagnosticosAoVivo(() => setVersao((atual) => atual + 1))

  const todos = lista?.itens ?? []
  const emAndamento = todos.filter((item) => ATIVAS.includes(item.status))
  const historico = todos.filter((item) => !ATIVAS.includes(item.status))
  const nomeDoCliente = clientes.find((cliente) => cliente.id === clienteId)?.nome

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

      <Group justify="space-between" align="flex-end" gap="md">
        <div>
          <Title order={1} fz={32}>
            Diagnósticos
          </Title>
          <Text c="dimmed" size="sm">
            {clienteId ? (nomeDoCliente ?? 'Cliente escolhido') : 'Todos os clientes'} · {nomeDoPeriodo(periodo)}
          </Text>
        </div>
        <Filtro filtro={filtro} clientes={clientes} comHoje />
      </Group>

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
          <Secao titulo="Histórico" carregando={lista.chave !== chave}>
            <Lista itens={historico} vazio={`Nenhum diagnóstico ${noPeriodo(periodo)}.`} />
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

type PropsSecao = { titulo: string; carregando?: boolean; children: ReactNode }

function Secao({ titulo, carregando = false, children }: PropsSecao) {
  return (
    <Stack gap="sm">
      <Group gap="sm">
        <Title order={2} fz={20}>
          {titulo}
        </Title>
        {carregando && <Loader size="sm" />}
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
