// Tela inicial do operador: a busca de cliente e o dashboard, com a visão de todos os clientes ou, escolhido um cliente, o histórico dele.

import {
  Alert,
  Anchor,
  Badge,
  Center,
  Group,
  Loader,
  SegmentedControl,
  Select,
  SimpleGrid,
  Stack,
  Table,
  Text,
  TextInput,
  Title,
} from '@mantine/core'
import { useEffect, useRef, useState, type FormEvent } from 'react'
import { Link, useNavigate, useSearchParams } from 'react-router'
import { BarraSegmentada, GraficoColunas, GraficoLinhas, Indicador, ListaDeBarras, Quadro } from '../componentes/Graficos'
import BotaoVoltar from '../componentes/BotaoVoltar'
import { IconeBusca } from '../componentes/Icones'
import Iniciais from '../componentes/Iniciais'
import {
  PERIODOS,
  carregarDashboard,
  listarClientesDoFiltro,
  useDashboardAoVivo,
  type DadosDashboard,
  type DiagnosticoDoPainel,
  type OpcaoCliente,
  type Periodo,
} from '../lib/dashboard'
import { numero } from '../lib/formato'
import {
  aparelhosMaisUsados,
  distribuicaoDoSinal,
  faixasDoWifi,
  formatarDiaHora,
  formatarDuracao,
  pontosDeAtencao,
  porDia,
  porDiagnostico,
  resultadoDosDiagnosticos,
  resumo,
  temMedidas,
  tiposDeConexao,
  type Item,
} from '../lib/indicadores'
import { STATUS } from '../lib/sessoes'

const COR = {
  um: 'var(--acs-serie-1)',
  dois: 'var(--acs-serie-2)',
  tres: 'var(--acs-serie-3)',
  neutro: 'var(--acs-neutro)',
}

const ESPERA_AO_VIVO_MS = 1500

function lerPeriodo(valor: string | null): Periodo {
  return PERIODOS.find((periodo) => periodo === Number(valor)) ?? 30
}

export default function Inicio() {
  const navegar = useNavigate()
  const [busca, setBusca] = useState('')
  const [parametros, setParametros] = useSearchParams()
  const dias = lerPeriodo(parametros.get('dias'))
  const clienteId = parametros.get('cliente')
  const chave = `${dias}|${clienteId ?? ''}`

  const [clientes, setClientes] = useState<OpcaoCliente[]>([])
  const [dados, setDados] = useState<(DadosDashboard & { chave: string }) | null>(null)
  const [erro, setErro] = useState<string | null>(null)
  const [versao, setVersao] = useState(0)
  const espera = useRef<ReturnType<typeof setTimeout>>(undefined)

  useEffect(() => {
    listarClientesDoFiltro()
      .then(setClientes)
      .catch(() => setClientes([]))
  }, [])

  useEffect(() => {
    let atual = true
    carregarDashboard(dias, clienteId)
      .then((carregados) => {
        if (!atual) return
        setErro(null)
        setDados({ ...carregados, chave: `${dias}|${clienteId ?? ''}` })
      })
      .catch((falha: Error) => {
        if (atual) setErro(falha.message)
      })
    return () => {
      atual = false
    }
  }, [dias, clienteId, versao])

  useDashboardAoVivo(() => {
    clearTimeout(espera.current)
    espera.current = setTimeout(() => setVersao((atual) => atual + 1), ESPERA_AO_VIVO_MS)
  })

  useEffect(() => () => clearTimeout(espera.current), [])

  function buscar(evento: FormEvent<HTMLFormElement>) {
    evento.preventDefault()
    const texto = busca.trim()
    navegar(texto ? `/clientes?busca=${encodeURIComponent(texto)}` : '/clientes')
  }

  function trocar(campo: 'dias' | 'cliente', valor: string | null) {
    const novos = new URLSearchParams(parametros)
    if (valor) novos.set(campo, valor)
    else novos.delete(campo)
    setParametros(novos, { replace: true })
  }

  const nomeDoCliente = clientes.find((cliente) => cliente.id === clienteId)?.nome
  const atualizando = dados !== null && dados.chave !== chave

  return (
    <Stack gap="lg">
      <Group gap={8}>
        <BotaoVoltar />
        <Text c="dimmed" size="sm" ml={4}>
          Início
        </Text>
      </Group>

      <Title order={1} fz={32}>
        Início
      </Title>

      <form onSubmit={buscar}>
        <TextInput
          placeholder="Buscar cliente por nome ou CPF"
          aria-label="Buscar cliente por nome ou CPF"
          leftSection={<IconeBusca tamanho={18} />}
          size="md"
          radius="xl"
          maw={520}
          value={busca}
          onChange={(evento) => setBusca(evento.currentTarget.value)}
        />
      </form>

      <Group justify="space-between" align="flex-end" gap="md" mt="sm">
        <div>
          <Group gap="sm">
            <Title order={2} fz={24}>
              Dashboard
            </Title>
            {atualizando && <Loader size="sm" />}
          </Group>
          <Text c="dimmed" size="sm">
            {clienteId ? 'Histórico do cliente escolhido' : 'Todos os clientes'} nos últimos {dias} dias
          </Text>
        </div>
        <Group gap="sm">
          <Select
            aria-label="Cliente do dashboard"
            placeholder="Todos os clientes"
            data={clientes.map((cliente) => ({ value: cliente.id, label: cliente.nome }))}
            value={clienteId}
            onChange={(valor) => trocar('cliente', valor)}
            searchable
            clearable
            nothingFoundMessage="Nenhum cliente encontrado"
            radius="xl"
            w={280}
          />
          <SegmentedControl
            aria-label="Período do dashboard"
            radius="xl"
            data={PERIODOS.map((periodo) => ({ value: String(periodo), label: `${periodo} dias` }))}
            value={String(dias)}
            onChange={(valor) => trocar('dias', valor)}
          />
        </Group>
      </Group>

      {erro && <Alert color="red">{erro}</Alert>}

      {dados === null ? (
        !erro && (
          <Center py="xl">
            <Loader />
          </Center>
        )
      ) : (
        <>
          {dados.cortado && (
            <Alert color="yellow">
              O período tem mais diagnósticos do que o painel carrega de uma vez. Escolha um período menor ou um cliente
              para ver tudo.
            </Alert>
          )}
          {clienteId ? (
            <VisaoDoCliente
              clienteId={clienteId}
              nome={nomeDoCliente ?? dados.diagnosticos[0]?.clienteNome ?? 'Cliente'}
              diagnosticos={dados.diagnosticos}
            />
          ) : (
            <VisaoGeral dados={dados} dias={dias} />
          )}
        </>
      )}
    </Stack>
  )
}

function comCores(itens: Item[]) {
  const cores = [COR.um, COR.dois, COR.tres]
  return itens.map((item, indice) => ({ ...item, cor: cores[indice] }))
}

function VisaoGeral({ dados, dias }: { dados: DadosDashboard; dias: Periodo }) {
  const { diagnosticos } = dados
  const r = resumo(diagnosticos)
  const diario = porDia(diagnosticos, dias)

  return (
    <Stack gap="lg">
      <SimpleGrid cols={{ base: 2, md: 4 }} spacing="md">
        <Indicador
          destaque
          rotulo="Diagnósticos"
          valor={numero(r.total)}
          detalhe={r.emAndamento ? `${r.emAndamento} em andamento agora` : 'Nenhum em andamento agora'}
        />
        <Indicador
          rotulo="Concluídos"
          valor={numero(r.concluidos)}
          detalhe={r.taxaConclusao === undefined ? undefined : `${numero(Math.round(r.taxaConclusao))}% dos diagnósticos abertos`}
        />
        <Indicador
          rotulo="Clientes atendidos"
          valor={numero(r.clientesAtendidos)}
          detalhe={dados.totalClientes === null ? undefined : `de ${dados.totalClientes} cadastrados`}
        />
        <Indicador
          rotulo="Com pontos de atenção"
          valor={r.medidos ? `${numero(Math.round((r.comAtencao / r.medidos) * 100))}%` : '—'}
          detalhe={r.medidos ? `${r.comAtencao} de ${r.medidos} diagnósticos com resultados` : 'Sem resultados no período'}
        />
        <Indicador rotulo="Download médio" valor={numero(r.downloadMedio, 'Mbps')} />
        <Indicador rotulo="Upload médio" valor={numero(r.uploadMedio, 'Mbps')} />
        <Indicador
          rotulo="Latência até a internet"
          valor={numero(r.latenciaInternetMedia, 'ms')}
          detalhe={`Até o roteador: ${numero(r.latenciaRoteadorMedia, 'ms')}`}
        />
        <Indicador rotulo="Duração média" valor={formatarDuracao(r.duracaoMedia)} detalhe="Do Iniciar ao fim dos testes" />
      </SimpleGrid>

      <div className="acs-quadros">
        <Quadro titulo="Diagnósticos por dia" descricao="Diagnósticos abertos em cada dia e quantos foram concluídos" largo>
          <GraficoColunas
            rotulos={diario.rotulos}
            unidade="qtd"
            vazio="Nenhum diagnóstico no período."
            series={[
              { nome: 'Concluídos', cor: COR.um, valores: diario.concluidos },
              { nome: 'Não concluídos', cor: COR.neutro, valores: diario.outros },
            ]}
          />
        </Quadro>
        <Quadro titulo="Resultado dos diagnósticos" descricao="Situação de cada diagnóstico">
          <ListaDeBarras itens={resultadoDosDiagnosticos(diagnosticos)} vazio="Nenhum diagnóstico no período." />
        </Quadro>

        <Quadro titulo="Velocidade da internet" descricao="Média por dia dos testes de velocidade" largo>
          <GraficoLinhas
            rotulos={diario.rotulos}
            unidade="Mbps"
            vazio="Nenhum teste de velocidade no período."
            series={[
              { nome: 'Download', cor: COR.um, valores: diario.download },
              { nome: 'Upload', cor: COR.dois, valores: diario.upload },
            ]}
          />
        </Quadro>
        <Quadro titulo="Pontos de atenção mais comuns" descricao="Diagnósticos em que cada ponto apareceu">
          <ListaDeBarras itens={pontosDeAtencao(diagnosticos)} vazio="Nenhum ponto de atenção no período." />
        </Quadro>

        <Quadro titulo="Latência" descricao="Tempo médio de resposta por dia" largo>
          <GraficoLinhas
            rotulos={diario.rotulos}
            unidade="ms"
            vazio="Nenhum teste de latência no período."
            series={[
              { nome: 'Até o roteador', cor: COR.dois, valores: diario.latenciaRoteador },
              { nome: 'Até a internet', cor: COR.um, valores: diario.latenciaInternet },
            ]}
          />
        </Quadro>
        <Quadro titulo="Sinal do Wi-Fi" descricao="Diagnósticos em cada faixa de sinal">
          <ListaDeBarras itens={distribuicaoDoSinal(diagnosticos)} vazio="Nenhum sinal medido no período." />
        </Quadro>

        <Quadro titulo="Rede usada no diagnóstico" descricao="Tipo de conexão e faixa do Wi-Fi">
          <Stack gap="lg">
            <BarraSegmentada itens={comCores(tiposDeConexao(diagnosticos))} vazio="Tipo de conexão não medido." />
            <BarraSegmentada itens={comCores(faixasDoWifi(diagnosticos))} vazio="Faixa do Wi-Fi não medida." />
          </Stack>
        </Quadro>
        <Quadro titulo="Aparelhos mais usados" descricao="Modelos distintos por cliente">
          <ListaDeBarras itens={aparelhosMaisUsados(diagnosticos)} vazio="Nenhum aparelho registrado." />
        </Quadro>
        <Quadro titulo="Situação dos clientes" descricao="Todos os clientes cadastrados">
          <ListaDeBarras
            itens={(dados.situacaoClientes ?? []).map((item) => ({ rotulo: item.texto, valor: item.quantidade }))}
            vazio="Nenhum cliente cadastrado."
          />
        </Quadro>
      </div>

      <Quadro titulo="Diagnósticos recentes" descricao="Os 10 últimos diagnósticos abertos no período">
        <TabelaDiagnosticos diagnosticos={diagnosticos.slice(0, 10)} comCliente />
      </Quadro>
    </Stack>
  )
}

type PropsCliente = { clienteId: string; nome: string; diagnosticos: DiagnosticoDoPainel[] }

function VisaoDoCliente({ clienteId, nome, diagnosticos }: PropsCliente) {
  const r = resumo(diagnosticos)
  const historico = porDiagnostico(diagnosticos)
  const ultimo = diagnosticos.find(temMedidas)

  return (
    <Stack gap="lg">
      <Group gap="md" wrap="nowrap">
        <Iniciais nome={nome} tamanho={56} />
        <div>
          <Text fw={800} fz={22}>
            {nome}
          </Text>
          <Anchor component={Link} to={`/clientes/${clienteId}`} size="sm" fw={600}>
            Abrir a ficha do cliente
          </Anchor>
        </div>
      </Group>

      <SimpleGrid cols={{ base: 2, md: 4 }} spacing="md">
        <Indicador
          destaque
          rotulo="Diagnósticos"
          valor={numero(r.total)}
          detalhe={`${r.concluidos} concluídos${r.emAndamento ? `, ${r.emAndamento} em andamento` : ''}`}
        />
        <Indicador
          rotulo="Último diagnóstico"
          valor={diagnosticos[0] ? formatarDiaHora(diagnosticos[0].criadoEm) : '—'}
          detalhe={diagnosticos[0] ? STATUS[diagnosticos[0].status].curto : 'Nenhum no período'}
        />
        <Indicador
          rotulo="Download médio"
          valor={numero(r.downloadMedio, 'Mbps')}
          detalhe={`Upload médio: ${numero(r.uploadMedio, 'Mbps')}`}
        />
        <Indicador
          rotulo="Latência até a internet"
          valor={numero(r.latenciaInternetMedia, 'ms')}
          detalhe={`Até o roteador: ${numero(r.latenciaRoteadorMedia, 'ms')}`}
        />
      </SimpleGrid>

      {ultimo ? (
        <UltimoDiagnostico diagnostico={ultimo} />
      ) : (
        <Quadro titulo="Último diagnóstico">
          <Text size="sm" c="dimmed">
            Nenhum diagnóstico com resultados no período escolhido.
          </Text>
        </Quadro>
      )}

      <div className="acs-quadros">
        <Quadro titulo="Velocidade em cada diagnóstico" largo>
          <GraficoLinhas
            rotulos={historico.rotulos}
            unidade="Mbps"
            vazio="Nenhum teste de velocidade no período."
            series={[
              { nome: 'Download', cor: COR.um, valores: historico.download },
              { nome: 'Upload', cor: COR.dois, valores: historico.upload },
            ]}
          />
        </Quadro>
        <Quadro titulo="Resultado dos diagnósticos" descricao="Situação de cada diagnóstico">
          <ListaDeBarras itens={resultadoDosDiagnosticos(diagnosticos)} vazio="Nenhum diagnóstico no período." />
        </Quadro>
        <Quadro titulo="Latência em cada diagnóstico" largo>
          <GraficoLinhas
            rotulos={historico.rotulos}
            unidade="ms"
            vazio="Nenhum teste de latência no período."
            series={[
              { nome: 'Até o roteador', cor: COR.dois, valores: historico.latenciaRoteador },
              { nome: 'Até a internet', cor: COR.um, valores: historico.latenciaInternet },
            ]}
          />
        </Quadro>
        <Quadro titulo="Pontos de atenção mais comuns" descricao="Diagnósticos em que cada ponto apareceu">
          <ListaDeBarras itens={pontosDeAtencao(diagnosticos)} vazio="Nenhum ponto de atenção no período." />
        </Quadro>
      </div>

      <Quadro titulo="Histórico de diagnósticos" descricao="Todos os diagnósticos do cliente no período">
        <TabelaDiagnosticos diagnosticos={diagnosticos} />
      </Quadro>
    </Stack>
  )
}

function Numero({ rotulo, valor }: { rotulo: string; valor: string }) {
  return (
    <Stack gap={2}>
      <Text size="sm" c="dimmed">
        {rotulo}
      </Text>
      <Text fz={22} fw={800} lh={1.2}>
        {valor}
      </Text>
    </Stack>
  )
}

function UltimoDiagnostico({ diagnostico }: { diagnostico: DiagnosticoDoPainel }) {
  const m = diagnostico.medidas
  const achados = [...diagnostico.achados].sort((a, b) => (a.nivel === b.nivel ? 0 : a.nivel === 'problema' ? -1 : 1))
  return (
    <Quadro
      titulo="Último diagnóstico com resultados"
      descricao={`${formatarDiaHora(diagnostico.criadoEm)}${diagnostico.aparelho ? ` · ${diagnostico.aparelho}` : ''}`}
    >
      <SimpleGrid cols={{ base: 2, sm: 3, lg: 6 }} spacing="lg">
        <Numero rotulo="Download" valor={numero(m.downloadMbps, 'Mbps')} />
        <Numero rotulo="Upload" valor={numero(m.uploadMbps, 'Mbps')} />
        <Numero rotulo="Latência até o roteador" valor={numero(m.latenciaRoteadorMs, 'ms')} />
        <Numero rotulo="Latência até a internet" valor={numero(m.latenciaInternetMs, 'ms')} />
        <Numero rotulo="Sinal do Wi-Fi" valor={numero(m.sinalDbm, 'dBm')} />
        <Numero rotulo="Faixa do Wi-Fi" valor={m.faixa ? `${m.faixa.replace('.', ',')} GHz` : '—'} />
      </SimpleGrid>
      <Stack gap={8}>
        <Text fw={700}>Pontos de atenção</Text>
        {achados.length === 0 ? (
          <Text size="sm" c="dimmed">
            Nenhum ponto de atenção pelas regras automáticas.
          </Text>
        ) : (
          achados.map((achado) => (
            <Group key={achado.mensagem} gap="sm" wrap="nowrap" align="flex-start">
              <Badge color={achado.nivel === 'problema' ? 'red' : 'yellow'} variant="light" style={{ flexShrink: 0 }}>
                {achado.nivel === 'problema' ? 'Problema' : 'Atenção'}
              </Badge>
              <Text size="sm">{achado.mensagem}</Text>
            </Group>
          ))
        )}
      </Stack>
      <Anchor component={Link} to={`/diagnosticos/${diagnostico.id}`} size="sm" fw={600}>
        Ver o diagnóstico completo
      </Anchor>
    </Quadro>
  )
}

function TabelaDiagnosticos({ diagnosticos, comCliente = false }: { diagnosticos: DiagnosticoDoPainel[]; comCliente?: boolean }) {
  if (diagnosticos.length === 0) {
    return (
      <Text size="sm" c="dimmed" ta="center" py="md">
        Nenhum diagnóstico no período.
      </Text>
    )
  }
  return (
    <Table.ScrollContainer minWidth={760}>
      <Table verticalSpacing="sm" highlightOnHover>
        <Table.Thead>
          <Table.Tr>
            <Table.Th>Data</Table.Th>
            {comCliente && <Table.Th>Cliente</Table.Th>}
            <Table.Th>Situação</Table.Th>
            <Table.Th ta="right">Download</Table.Th>
            <Table.Th ta="right">Upload</Table.Th>
            <Table.Th ta="right">Latência</Table.Th>
            <Table.Th ta="right">Sinal</Table.Th>
            <Table.Th>Pontos de atenção</Table.Th>
          </Table.Tr>
        </Table.Thead>
        <Table.Tbody>
          {diagnosticos.map((d) => (
            <Table.Tr key={d.id}>
              <Table.Td>
                <Anchor component={Link} to={`/diagnosticos/${d.id}`} size="sm" fw={600}>
                  {formatarDiaHora(d.criadoEm)}
                </Anchor>
              </Table.Td>
              {comCliente && (
                <Table.Td>
                  {d.clienteId ? (
                    <Anchor component={Link} to={`/?cliente=${d.clienteId}`} size="sm" fw={600}>
                      {d.clienteNome}
                    </Anchor>
                  ) : (
                    <Text size="sm" c="dimmed">
                      {d.clienteNome}
                    </Text>
                  )}
                </Table.Td>
              )}
              <Table.Td>
                <Badge color={STATUS[d.status].cor} variant="light">
                  {STATUS[d.status].curto}
                </Badge>
              </Table.Td>
              <Table.Td ta="right">{numero(d.medidas.downloadMbps, 'Mbps')}</Table.Td>
              <Table.Td ta="right">{numero(d.medidas.uploadMbps, 'Mbps')}</Table.Td>
              <Table.Td ta="right">{numero(d.medidas.latenciaInternetMs, 'ms')}</Table.Td>
              <Table.Td ta="right">{numero(d.medidas.sinalDbm, 'dBm')}</Table.Td>
              <Table.Td>
                <Text size="sm" c={d.achados.length ? undefined : 'dimmed'}>
                  {d.achados.length === 0 ? (temMedidas(d) ? 'Nenhum' : '—') : `${d.regras.length} ${d.regras.length === 1 ? 'ponto' : 'pontos'}`}
                </Text>
              </Table.Td>
            </Table.Tr>
          ))}
        </Table.Tbody>
      </Table>
    </Table.ScrollContainer>
  )
}
