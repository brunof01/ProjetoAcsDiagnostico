// Quadro "Diagnóstico com código" da ficha: gera o código e acompanha a sessão ao vivo.

import { Alert, Button, Group, Loader, Paper, Stack, Text, Title } from '@mantine/core'
import { useCallback, useEffect, useState } from 'react'
import {
  ATIVAS,
  STATUS,
  buscarUltimaSessao,
  cancelarSessao,
  descreverAparelho,
  gerarCodigo,
  prazoDoCodigo,
  useSessoesAoVivo,
  type Sessao,
} from '../lib/sessoes'
import Confirmacao from './Confirmacao'

type Acao = 'gerar' | 'cancelar'

export default function CodigoDiagnostico({ clienteId }: { clienteId: string }) {
  const [sessao, setSessao] = useState<Sessao | null>(null)
  const [carregando, setCarregando] = useState(true)
  const [enviando, setEnviando] = useState(false)
  const [erro, setErro] = useState<string | null>(null)
  const [confirmar, setConfirmar] = useState<Acao | null>(null)

  const atualizar = useCallback(async () => {
    try {
      const ultima = await buscarUltimaSessao(clienteId)
      setSessao((atual) => (ultima && (ATIVAS.includes(ultima.status) || ultima.id === atual?.id) ? ultima : null))
    } catch (falha) {
      setErro((falha as Error).message)
    } finally {
      setCarregando(false)
    }
  }, [clienteId])

  useSessoesAoVivo(clienteId, atualizar)

  async function executar(acao: Acao) {
    setConfirmar(null)
    setErro(null)
    setEnviando(true)
    try {
      if (acao === 'gerar') await gerarCodigo(clienteId)
      else if (sessao) await cancelarSessao(sessao.id)
      await atualizar()
    } catch (falha) {
      setErro((falha as Error).message)
    } finally {
      setEnviando(false)
    }
  }

  const ativa = sessao !== null && ATIVAS.includes(sessao.status)
  const emAndamento = sessao?.status === 'conectado' || sessao?.status === 'em_execucao'
  const pedir = (acao: Acao) => (emAndamento ? setConfirmar(acao) : executar(acao))

  if (carregando) {
    return (
      <Paper withBorder p="lg" radius="md">
        <Group>
          <Title order={4}>Diagnóstico com código</Title>
          <Loader size="sm" />
        </Group>
      </Paper>
    )
  }

  return (
    <Paper withBorder p="lg" radius="md">
      <Stack>
        <Title order={4}>Diagnóstico com código</Title>

        {!sessao && (
          <Text c="dimmed">
            Gere um código e passe ao cliente para ele digitar no app, em "Diagnóstico com código".
          </Text>
        )}

        {sessao && (
          <Stack gap="xs">
            <Text fw={600} c={STATUS[sessao.status].cor}>
              {STATUS[sessao.status].texto}
            </Text>
            {(sessao.status === 'aguardando' || sessao.status === 'conectado') && (
              <>
                <Text ff="monospace" fz={48} fw={700} lts={8}>
                  {sessao.codigo.slice(0, 3)} {sessao.codigo.slice(3)}
                </Text>
                <Contagem expiraEm={prazoDoCodigo(sessao)} />
                {sessao.status === 'conectado' && (
                  <Text size="sm" c="dimmed">
                    Se o cliente sair antes de iniciar, ele pode digitar o mesmo código de novo.
                  </Text>
                )}
              </>
            )}
            {sessao.aparelho && sessao.status !== 'aguardando' && (
              <Text size="sm">Celular do cliente: {descreverAparelho(sessao.aparelho)}</Text>
            )}
          </Stack>
        )}

        {erro && <Alert color="red">{erro}</Alert>}

        <Group>
          <Button loading={enviando} onClick={() => pedir('gerar')}>
            {ativa ? 'Gerar novo código' : 'Gerar código'}
          </Button>
          {ativa && (
            <Button variant="default" disabled={enviando} onClick={() => pedir('cancelar')}>
              Cancelar
            </Button>
          )}
        </Group>
      </Stack>

      <Confirmacao
        aberto={confirmar !== null}
        titulo={confirmar === 'gerar' ? 'Gerar novo código' : 'Cancelar diagnóstico'}
        texto="O cliente já está com o diagnóstico aberto no app. Continuar vai encerrar esse atendimento."
        rotulo={confirmar === 'gerar' ? 'Gerar novo código' : 'Cancelar diagnóstico'}
        cor="orange"
        aoFechar={() => setConfirmar(null)}
        aoConfirmar={() => (confirmar ? executar(confirmar) : Promise.resolve())}
      />
    </Paper>
  )
}

function Contagem({ expiraEm }: { expiraEm: string }) {
  const [agora, setAgora] = useState(() => Date.now())

  useEffect(() => {
    const relogio = setInterval(() => setAgora(Date.now()), 1000)
    return () => clearInterval(relogio)
  }, [])

  const restante = Math.max(0, Math.ceil((new Date(expiraEm).getTime() - agora) / 1000))
  if (restante === 0) {
    return <Text c="dimmed">Tempo esgotado. O código vai aparecer como expirado em instantes.</Text>
  }
  const minutos = Math.floor(restante / 60)
  const segundos = String(restante % 60).padStart(2, '0')
  return (
    <Text c={restante <= 60 ? 'red' : 'dimmed'}>
      Expira em {minutos}:{segundos}
    </Text>
  )
}
