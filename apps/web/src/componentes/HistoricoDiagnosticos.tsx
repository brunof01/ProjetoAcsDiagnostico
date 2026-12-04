// Histórico de diagnósticos da ficha: os que chegaram a começar, com a velocidade de cada um em barras para comparar os atendimentos.

import { Alert, Badge, Group, Loader, Stack, Text, Title } from '@mantine/core'
import { useCallback, useState } from 'react'
import { Link } from 'react-router'
import { LIMITE_HISTORICO, buscarHistorico, type ItemHistorico } from '../lib/diagnosticos'
import { numero, quando } from '../lib/formato'
import { STATUS, useSessoesAoVivo } from '../lib/sessoes'
import { IconeSeta } from './Icones'

export default function HistoricoDiagnosticos({ clienteId }: { clienteId: string }) {
  const [itens, setItens] = useState<ItemHistorico[] | null>(null)
  const [erro, setErro] = useState<string | null>(null)

  const atualizar = useCallback(async () => {
    try {
      setItens(await buscarHistorico(clienteId))
      setErro(null)
    } catch (falha) {
      setErro((falha as Error).message)
    }
  }, [clienteId])

  useSessoesAoVivo(clienteId, atualizar)

  const maior = Math.max(0, ...(itens ?? []).flatMap((item) => [item.velocidade?.download_mbps ?? 0, item.velocidade?.upload_mbps ?? 0]))

  return (
    <Stack gap="md">
      <Group gap="sm">
        <Title order={2} fz={20}>
          Histórico de diagnósticos
        </Title>
        {itens === null && !erro && <Loader size="sm" />}
      </Group>
      {erro && <Alert color="red">{erro}</Alert>}
      {itens?.length === 0 && (
        <Text c="dimmed" size="sm">
          Nenhum diagnóstico feito ainda.
        </Text>
      )}
      {itens && itens.length > 0 && (
        <Stack gap={10}>
          {itens.map((item) => {
            const status = STATUS[item.status]
            const download = item.velocidade?.download_mbps
            const upload = item.velocidade?.upload_mbps
            return (
              <Link key={item.id} to={`/diagnosticos/${item.id}`} className="acs-cartao-lista">
                <Text fw={700} style={{ flex: '0 0 130px' }}>
                  {quando(item.criado_em)}
                </Text>
                <Badge color={status.cor} variant="light">
                  {status.curto}
                </Badge>
                <Stack gap={6} style={{ flex: '1 1 220px' }}>
                  <Velocidade rotulo="Download" valor={download} maior={maior} destaque />
                  <Velocidade rotulo="Upload" valor={upload} maior={maior} />
                </Stack>
                <Text c="dimmed" component="span" style={{ display: 'flex' }}>
                  <IconeSeta tamanho={18} />
                </Text>
              </Link>
            )
          })}
        </Stack>
      )}
      {itens?.length === LIMITE_HISTORICO && (
        <Text size="sm" c="dimmed">
          Mostrando os {LIMITE_HISTORICO} diagnósticos mais recentes.
        </Text>
      )}
    </Stack>
  )
}

type PropsVelocidade = { rotulo: string; valor: number | undefined; maior: number; destaque?: boolean }

function Velocidade({ rotulo, valor, maior, destaque = false }: PropsVelocidade) {
  const largura = valor !== undefined && maior > 0 ? Math.max(2, (valor / maior) * 100) : 0
  return (
    <Group gap="sm" wrap="nowrap">
      <Text size="xs" c="dimmed" w={64}>
        {rotulo}
      </Text>
      <div className="acs-barra" data-destaque={destaque} style={{ flex: 1 }} aria-hidden="true">
        <span style={{ width: `${largura}%` }} />
      </div>
      <Text size="xs" fw={700} w={72} ta="right">
        {valor === undefined ? 'sem medida' : numero(valor, 'Mbps')}
      </Text>
    </Group>
  )
}
