// Quadro "Diagnóstico com código" da ficha: gera o código e acompanha a sessão ao vivo, com o trilho de etapas.

import { Alert, Button, CopyButton, Group, Loader, Stack, Text, Title } from '@mantine/core'
import { useCallback, useEffect, useState } from 'react'
import { Link } from 'react-router'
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
  type StatusSessao,
} from '../lib/sessoes'
import Confirmacao from './Confirmacao'

type Acao = 'gerar' | 'cancelar'

// Cor clara de cada status para ler sobre o fundo em degradê azul e turquesa do quadro.
const COR_NO_BLOCO: Record<StatusSessao, string> = {
  aguardando: '#7fd3f7',
  conectado: '#7fe0ee',
  em_execucao: '#7fe0ee',
  concluido: '#6ee0a0',
  expirado: '#b8c7da',
  cancelado: '#b8c7da',
  invalidado: '#ff9a9a',
  interrompido: '#ffb36b',
}

// Etapa do trilho de cada status; 0 = o atendimento terminou fora do caminho normal.
const ETAPA: Record<StatusSessao, number> = {
  aguardando: 1,
  conectado: 2,
  em_execucao: 3,
  concluido: 4,
  expirado: 0,
  cancelado: 0,
  invalidado: 0,
  interrompido: 0,
}

const PASSOS = ['Aguardando', 'Conectado', 'Em execução', 'Concluído']

const TEM_RESULTADOS: StatusSessao[] = ['em_execucao', 'concluido', 'interrompido']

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
      <section className="acs-bloco">
        <Group>
          <Title order={2} fz={20} c="white">
            Diagnóstico com código
          </Title>
          <Loader size="sm" color="white" />
        </Group>
      </section>
    )
  }

  const etapa = sessao ? ETAPA[sessao.status] : 0
  const mostraCodigo = sessao?.status === 'aguardando' || sessao?.status === 'conectado'

  return (
    <section className="acs-bloco">
      <Stack gap="lg">
        <Group justify="space-between">
          <Title order={2} fz={20} c="white">
            Diagnóstico com código
          </Title>
          {sessao && (
            <Text
              component="span"
              size="sm"
              fw={600}
              px={14}
              py={6}
              style={{
                borderRadius: 999,
                background: 'rgba(255, 255, 255, 0.1)',
                color: COR_NO_BLOCO[sessao.status],
              }}
            >
              {STATUS[sessao.status].texto}
            </Text>
          )}
        </Group>

        {!sessao && (
          <Text c="#c8d5e5">
            Gere um código e passe ao cliente para ele digitar no app, em "Diagnóstico com código".
          </Text>
        )}

        {sessao && etapa > 0 && <Trilho etapa={etapa} />}

        {sessao && etapa === 0 && (
          <Text
            fw={600}
            px={18}
            py={14}
            style={{ borderRadius: 18, background: 'rgba(255, 255, 255, 0.08)', color: COR_NO_BLOCO[sessao.status] }}
          >
            {STATUS[sessao.status].texto}
          </Text>
        )}

        {sessao && mostraCodigo && (
          <Group gap={10} align="center">
            <Group gap={10} aria-label={`Código ${sessao.codigo}`}>
              {sessao.codigo.split('').map((digito, posicao) => (
                <span key={posicao} className="acs-digito" style={posicao === 3 ? { marginLeft: 14 } : undefined}>
                  {digito}
                </span>
              ))}
            </Group>
            <CopyButton value={sessao.codigo}>
              {({ copied, copy }) => (
                <Button ml={6} variant={copied ? 'filled' : 'light'} onClick={copy}>
                  {copied ? 'Copiado' : 'Copiar'}
                </Button>
              )}
            </CopyButton>
            <span style={{ flexGrow: 1 }} />
            <Contagem expiraEm={prazoDoCodigo(sessao)} />
          </Group>
        )}

        {sessao?.status === 'conectado' && (
          <Text size="sm" c="#c8d5e5">
            Se o cliente sair antes de iniciar, ele pode digitar o mesmo código de novo.
          </Text>
        )}
        {sessao?.aparelho && sessao.status !== 'aguardando' && (
          <Text size="sm" c="white">
            Celular do cliente: {descreverAparelho(sessao.aparelho)}
          </Text>
        )}

        {erro && <Alert color="red">{erro}</Alert>}

        <Group>
          {sessao && TEM_RESULTADOS.includes(sessao.status) && (
            <Button size="md" variant="white" color="dark" component={Link} to={`/diagnosticos/${sessao.id}`}>
              {sessao.status === 'em_execucao' ? 'Acompanhar resultados' : 'Ver resultados'}
            </Button>
          )}
          <Button size="md" variant="white" loading={enviando} onClick={() => pedir('gerar')}>
            {ativa ? 'Gerar novo código' : 'Gerar código'}
          </Button>
          {ativa && (
            <Button
              size="md"
              variant="outline"
              color="gray.0"
              c="white"
              disabled={enviando}
              onClick={() => pedir('cancelar')}
            >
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
        cor={confirmar === 'cancelar' ? 'red' : undefined}
        aoFechar={() => setConfirmar(null)}
        aoConfirmar={() => (confirmar ? executar(confirmar) : Promise.resolve())}
      />
    </section>
  )
}

function Trilho({ etapa }: { etapa: number }) {
  return (
    <div style={{ display: 'grid', gridTemplateColumns: 'repeat(4, minmax(0, 1fr))' }}>
      {PASSOS.map((rotulo, indice) => {
        const numero = indice + 1
        const aceso = numero <= etapa
        const atual = numero === etapa && etapa !== 4
        return (
          <div key={rotulo} style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 8 }}>
            <div style={{ display: 'flex', alignItems: 'center', width: '100%' }}>
              <span className="acs-trilho-linha" data-oculto={indice === 0} data-aceso={numero <= etapa} />
              <span className="acs-passo" data-aceso={aceso} aria-current={atual ? 'step' : undefined}>
                {numero}
              </span>
              <span className="acs-trilho-linha" data-oculto={indice === 3} data-aceso={numero < etapa} />
            </div>
            <Text size="xs" fw={atual ? 700 : 500} c={aceso ? 'white' : '#b8c7da'} ta="center">
              {rotulo}
            </Text>
          </div>
        )
      })}
    </div>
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
    return (
      <Text size="sm" c="#c8d5e5" maw={260}>
        Tempo esgotado. O código vai aparecer como expirado em instantes.
      </Text>
    )
  }
  const minutos = Math.floor(restante / 60)
  const segundos = String(restante % 60).padStart(2, '0')
  const cor = restante <= 60 ? '#ff9a9a' : '#5ee6d6'
  return (
    <div className="acs-anel" style={{ borderTopColor: cor, borderRightColor: cor }} role="timer">
      <Text fw={800} fz={20} c={restante <= 60 ? '#ff9a9a' : 'white'}>
        {minutos}:{segundos}
      </Text>
      <Text fz={10} c="#b8c7da">
        expira em
      </Text>
    </div>
  )
}
