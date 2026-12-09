// Tela inicial do operador: o dashboard, com a visão de todos os clientes ou, escolhido um cliente, o histórico dele.

import {
  Alert,
  Anchor,
  Badge,
  Center,
  Group,
  Loader,
  SimpleGrid,
  Stack,
  Table,
  Text,
  Title,
} from '@mantine/core'
import { useEffect, useRef, useState } from 'react'
import { Link } from 'react-router'
import { BarraSegmentada, GraficoColunas, GraficoLinhas, Indicador, ListaDeBarras, Quadro } from '../componentes/Graficos'
import Filtro from '../componentes/Filtro'
import { useFiltro } from '../componentes/useFiltro'
import Iniciais from '../componentes/Iniciais'
import {
  carregarDashboard,
  listarClientesDoFiltro,
  useDashboardAoVivo,
  type DadosDashboard,
  type DiagnosticoDoPainel,
  type OpcaoCliente,
} from '../lib/dashboard'
import { numero } from '../lib/formato'
import { limitesDoPeriodo, nomeDoPeriodo, type Periodo } from '../lib/periodo'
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
const PERIODO_PADRAO = '30'

/** Primeiro e último dia que os gráficos por dia mostram; em todos os períodos, começa no diagnóstico mais antigo. */
function diasDoGrafico(periodo: Periodo, diagnosticos: DiagnosticoDoPainel[]): [Date, Date] {
  if (periodo.tipo === 'intervalo') return [periodo.de, periodo.ate]
  const hoje = new Date()
  const { inicio } = limitesDoPeriodo(periodo)
  const maisAntigo = diagnosticos.reduce<Date | null>((menor, d) => (!menor || d.criadoEm < menor ? d.criadoEm : menor), null)
  return [inicio ?? maisAntigo ?? hoje, hoje]
}

export default function Inicio() {
  const filtro = useFiltro(PERIODO_PADRAO)
  const { periodo, clienteId, chave } = filtro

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
    carregarDashboard(periodo, clienteId)
      .then((carregados) => {
        if (!atual) return
        setErro(null)
        setDados({ ...carregados, chave })
      })
      .catch((falha: Error) => {
        if (atual) setErro(falha.message)
      })
    return () => {
      atual = false
    }
  }, [periodo, clienteId, chave, versao])

  useDashboardAoVivo(() => {
    clearTimeout(espera.current)
    espera.current = setTimeout(() => setVersao((atual) => atual + 1), ESPERA_AO_VIVO_MS)
  })

  useEffect(() => () => clearTimeout(espera.current), [])

  const nomeDoCliente = clientes.find((cliente) => cliente.id === clienteId)?.nome
  const atualizando = dados !== null && dados.chave !== chave

  return (
    <Stack gap="lg" mt={-12}>
      <Stack gap={4}>
        <Title order={1} fz={32} lh={1.15}>
          Início
        </Title>

        <Group justify="space-between" align="flex-end" gap="md">
          <div>
            <Group gap="sm">
              <Title order={2} fz={24}>
                Dashboard
              </Title>
              {atualizando && <Loader size="sm" />}
            </Group>
            <Text c="dimmed" size="sm">
              {clienteId ? (nomeDoCliente ?? 'Cliente escolhido') : 'Todos os clientes'} · {nomeDoPeriodo(periodo)}
            </Text>
          </div>
          <Filtro filtro={filtro} clientes={clientes} />
        </Group>
      </Stack>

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
              endereco={filtro.endereco}
            />
          ) : (
            <VisaoGeral dados={dados} periodo={periodo} endereco={filtro.endereco} />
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

function VisaoGeral({ dados, periodo, endereco }: { dados: DadosDashboard; periodo: Periodo; endereco: string }) {
  const { diagnosticos } = dados
  const r = resumo(diagnosticos)
  const diario = porDia(diagnosticos, ...diasDoGrafico(periodo, diagnosticos))
  const cada = diario.porMes ? 'mês' : 'dia'

  return (
    <Stack gap="lg">
      <SimpleGrid cols={{ base: 2, md: 4 }} spacing="md">
        <Indicador
          destaque
          rotulo="Sessões de diagnóstico"
          valor={numero(r.total)}
          detalhe={r.emAndamento ? `${r.emAndamento} em andamento agora` : 'Nenhum em andamento agora'}
          para={`/diagnosticos?${endereco}`}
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
        <Quadro titulo={`Diagnósticos por ${cada}`} descricao={`Diagnósticos abertos em cada ${cada} e quantos foram concluídos`} largo>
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

        <Quadro titulo="Velocidade da internet" descricao={`Média por ${cada} dos testes de velocidade`} largo>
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

        <Quadro titulo="Latência" descricao={`Tempo médio de resposta por ${cada}`} largo>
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

type PropsCliente = { clienteId: string; nome: string; diagnosticos: DiagnosticoDoPainel[]; endereco: string }

function VisaoDoCliente({ clienteId, nome, diagnosticos, endereco }: PropsCliente) {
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
          rotulo="Sessões de diagnóstico"
          valor={numero(r.total)}
          detalhe={`${r.concluidos} concluídos${r.emAndamento ? `, ${r.emAndamento} em andamento` : ''}`}
          para={`/diagnosticos?${endereco}`}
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
