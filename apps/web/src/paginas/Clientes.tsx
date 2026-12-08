// Lista de clientes com busca por nome ou CPF (que pode vir pronta do Início, em ?busca=), o último diagnóstico de cada um e o botão de cadastro.

import { Alert, Anchor, Badge, Button, Center, Group, Loader, Paper, Stack, Text, TextInput, Title } from '@mantine/core'
import { useDebouncedValue } from '@mantine/hooks'
import { useEffect, useRef, useState } from 'react'
import { Link, useSearchParams } from 'react-router'
import BotaoVoltar from '../componentes/BotaoVoltar'
import CadastroCliente from '../componentes/CadastroCliente'
import { IconeBusca, IconeMais, IconeSeta } from '../componentes/Icones'
import Iniciais from '../componentes/Iniciais'
import { LIMITE_LISTA, buscarClientes, situacaoDe, useClientesAoVivo, type Cliente } from '../lib/clientes'
import { mascararCpf } from '../lib/cpf'
import { buscarUltimosDiagnosticos, useDashboardAoVivo, type DiagnosticoDoPainel } from '../lib/dashboard'
import { numero } from '../lib/formato'
import { formatarDiaHora, temMedidas } from '../lib/indicadores'
import { STATUS } from '../lib/sessoes'

const ESPERA_AO_VIVO_MS = 1500

export default function Clientes() {
  const [parametros] = useSearchParams()
  const [busca, setBusca] = useState(() => parametros.get('busca') ?? '')
  const [termo] = useDebouncedValue(busca, 300)
  const [clientes, setClientes] = useState<Cliente[] | null>(null)
  const [erro, setErro] = useState<string | null>(null)
  const [versao, setVersao] = useState(0)
  const [cadastroAberto, setCadastroAberto] = useState(false)
  const [ultimos, setUltimos] = useState<Map<string, DiagnosticoDoPainel>>(new Map())
  const [erroUltimos, setErroUltimos] = useState(false)
  const [versaoDiagnosticos, setVersaoDiagnosticos] = useState(0)
  const espera = useRef<ReturnType<typeof setTimeout>>(undefined)

  useEffect(() => {
    let atual = true
    buscarClientes(termo)
      .then((lista) => {
        if (!atual) return
        setErro(null)
        setClientes(lista)
      })
      .catch((falha: Error) => {
        if (!atual) return
        setErro(falha.message)
        setClientes([])
      })
    return () => {
      atual = false
    }
  }, [termo, versao])

  useClientesAoVivo(() => setVersao((atual) => atual + 1))

  useEffect(() => {
    if (!clientes) return
    let atual = true
    buscarUltimosDiagnosticos(clientes.map((cliente) => cliente.id))
      .then((mapa) => {
        if (!atual) return
        setErroUltimos(false)
        setUltimos(mapa)
      })
      .catch(() => {
        if (atual) setErroUltimos(true)
      })
    return () => {
      atual = false
    }
  }, [clientes, versaoDiagnosticos])

  useDashboardAoVivo(() => {
    clearTimeout(espera.current)
    espera.current = setTimeout(() => setVersaoDiagnosticos((atual) => atual + 1), ESPERA_AO_VIVO_MS)
  })

  useEffect(() => () => clearTimeout(espera.current), [])

  return (
    <Stack gap="lg">
      <Group gap={8}>
        <BotaoVoltar acima="/" />
        <Anchor component={Link} to="/" fw={600} size="sm" ml={4}>
          Início
        </Anchor>
        <Text c="dimmed" size="sm">
          / Clientes
        </Text>
      </Group>

      <Group justify="space-between">
        <Title order={1} fz={32}>
          Clientes
        </Title>
        <Button size="md" leftSection={<IconeMais tamanho={16} />} onClick={() => setCadastroAberto(true)}>
          Cadastrar cliente
        </Button>
      </Group>

      <TextInput
        placeholder="Buscar por nome ou CPF"
        aria-label="Buscar por nome ou CPF"
        leftSection={<IconeBusca tamanho={18} />}
        size="md"
        radius="xl"
        maw={520}
        value={busca}
        onChange={(evento) => setBusca(evento.currentTarget.value)}
      />

      {erro && <Alert color="red">{erro}</Alert>}
      {erroUltimos && <Alert color="yellow">Não foi possível carregar o último diagnóstico dos clientes.</Alert>}

      {clientes === null ? (
        <Center py="xl">
          <Loader />
        </Center>
      ) : clientes.length === 0 ? (
        <Paper p="xl">
          <Text c="dimmed" ta="center">
            {termo.trim() ? 'Nenhum cliente encontrado.' : 'Nenhum cliente cadastrado ainda.'}
          </Text>
        </Paper>
      ) : (
        <Stack gap={10}>
          <div className="acs-linha-cliente acs-cabecalho-clientes" aria-hidden="true">
            <span>Cliente</span>
            <span>Último diagnóstico</span>
            <span>Situação</span>
            <span data-numero>Download</span>
            <span data-numero>Upload</span>
            <span data-numero>Latência</span>
            <span data-numero>Sinal</span>
            <span>Pontos de atenção</span>
            <span>Conta</span>
            <span />
          </div>
          {clientes.map((cliente) => (
            <LinhaCliente key={cliente.id} cliente={cliente} ultimo={ultimos.get(cliente.id)} />
          ))}
        </Stack>
      )}

      {clientes?.length === LIMITE_LISTA && (
        <Text size="sm" c="dimmed">
          Mostrando os {LIMITE_LISTA} primeiros em ordem alfabética. Refine a busca para encontrar outros.
        </Text>
      )}

      <CadastroCliente
        aberto={cadastroAberto}
        aoFechar={() => setCadastroAberto(false)}
        aoCadastrar={() => setVersao((atual) => atual + 1)}
      />
    </Stack>
  )
}

function LinhaCliente({ cliente, ultimo }: { cliente: Cliente; ultimo: DiagnosticoDoPainel | undefined }) {
  const situacao = situacaoDe(cliente)
  const m = ultimo?.medidas
  const pontos = ultimo ? ultimo.regras.length : 0
  return (
    <Link to={`/clientes/${cliente.id}`} className="acs-cartao-lista acs-linha-cliente">
      <Group gap="sm" wrap="nowrap" style={{ minWidth: 0 }}>
        <Iniciais nome={cliente.nome} />
        <div style={{ minWidth: 0 }}>
          <Text fw={700} truncate>
            {cliente.nome}
          </Text>
          <Text ff="monospace" c="dimmed" size="xs">
            {mascararCpf(cliente.cpf)}
          </Text>
        </div>
      </Group>
      <Text size="sm" fw={600} c={ultimo ? undefined : 'dimmed'}>
        {ultimo ? formatarDiaHora(ultimo.criadoEm) : 'Nenhum ainda'}
      </Text>
      <div>
        {ultimo && (
          <Badge color={STATUS[ultimo.status].cor} variant="light">
            {STATUS[ultimo.status].curto}
          </Badge>
        )}
      </div>
      <Text size="sm" data-numero>
        {numero(m?.downloadMbps, 'Mbps')}
      </Text>
      <Text size="sm" data-numero>
        {numero(m?.uploadMbps, 'Mbps')}
      </Text>
      <Text size="sm" data-numero>
        {numero(m?.latenciaInternetMs, 'ms')}
      </Text>
      <Text size="sm" data-numero>
        {numero(m?.sinalDbm, 'dBm')}
      </Text>
      <Text size="sm" c={pontos ? undefined : 'dimmed'}>
        {!ultimo || !temMedidas(ultimo) ? '—' : pontos === 0 ? 'Nenhum' : `${pontos} ${pontos === 1 ? 'ponto' : 'pontos'}`}
      </Text>
      <div>
        <Badge color={situacao.cor} variant="light">
          {situacao.texto}
        </Badge>
      </div>
      <Text c="dimmed" component="span" style={{ display: 'flex' }}>
        <IconeSeta tamanho={18} />
      </Text>
    </Link>
  )
}
