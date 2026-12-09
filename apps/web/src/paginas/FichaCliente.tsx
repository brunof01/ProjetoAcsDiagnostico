// Ficha do cliente: dados, situação, as ações do operador (editar nome, resetar senha, bloquear e excluir), o atalho para o dashboard dele e o histórico de diagnósticos.

import { Alert, Anchor, Badge, Button, Center, Group, Loader, Modal, Stack, Text, TextInput, Title } from '@mantine/core'
import { notifications } from '@mantine/notifications'
import { useEffect, useState, type FormEvent } from 'react'
import { Link, useNavigate, useParams } from 'react-router'
import BotaoVoltar from '../componentes/BotaoVoltar'
import CodigoDiagnostico from '../componentes/CodigoDiagnostico'
import Confirmacao from '../componentes/Confirmacao'
import HistoricoDiagnosticos from '../componentes/HistoricoDiagnosticos'
import Iniciais from '../componentes/Iniciais'
import SenhaTemporaria from '../componentes/SenhaTemporaria'
import {
  alterarNome,
  buscarCliente,
  definirBloqueio,
  excluirCliente,
  resetarSenha,
  situacaoDe,
  useClienteAoVivo,
  type Cliente,
} from '../lib/clientes'
import { mascararCpf } from '../lib/cpf'

type Acao = 'nome' | 'senha' | 'bloqueio' | 'exclusao'

export default function FichaCliente() {
  const { id = '' } = useParams()
  const navegar = useNavigate()
  const [cliente, setCliente] = useState<Cliente | null>(null)
  const [carregando, setCarregando] = useState(true)
  const [erro, setErro] = useState<string | null>(null)
  const [versao, setVersao] = useState(0)
  const [acao, setAcao] = useState<Acao | null>(null)
  const [senha, setSenha] = useState<string | null>(null)

  useEffect(() => {
    let atual = true
    buscarCliente(id)
      .then((encontrado) => {
        if (!atual) return
        setErro(null)
        setCliente(encontrado)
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

  const fechar = () => setAcao(null)
  const recarregar = () => setVersao((atual) => atual + 1)

  useClienteAoVivo(id, recarregar)

  async function resetar() {
    const senhaNova = await resetarSenha(id)
    fechar()
    setSenha(senhaNova)
    recarregar()
  }

  async function alternarBloqueio(bloquear: boolean) {
    await definirBloqueio(id, bloquear)
    fechar()
    notifications.show({ color: 'turquesa', message: bloquear ? 'Cliente bloqueado.' : 'Cliente desbloqueado.' })
    recarregar()
  }

  async function excluir() {
    await excluirCliente(id)
    notifications.show({ color: 'turquesa', message: 'Cliente excluído.' })
    navegar('/clientes', { replace: true })
  }

  const caminho = (
    <Group gap={8}>
      <BotaoVoltar acima="/clientes" />
      <Anchor component={Link} to="/clientes" fw={600} size="sm" ml={4}>
        Clientes
      </Anchor>
      <Text c="dimmed" size="sm">
        /
      </Text>
      <Text c="dimmed" size="sm">
        {cliente?.nome ?? 'Ficha do cliente'}
      </Text>
    </Group>
  )

  if (carregando) {
    return (
      <Center py="xl">
        <Loader />
      </Center>
    )
  }
  if (erro || !cliente) {
    return (
      <Stack>
        {caminho}
        <Alert color={erro ? 'red' : 'yellow'}>{erro ?? 'Cliente não encontrado. Ele pode ter sido excluído.'}</Alert>
      </Stack>
    )
  }

  const situacao = situacaoDe(cliente)

  return (
    <Stack gap="lg">
      {caminho}

      <Group justify="space-between" align="center">
        <Group gap="md" wrap="nowrap">
          <Iniciais nome={cliente.nome} tamanho={68} />
          <Stack gap={4}>
            <Title order={1} fz={30}>
              {cliente.nome}
            </Title>
            <Text ff="monospace" c="dimmed" size="sm">
              CPF {mascararCpf(cliente.cpf)}
            </Text>
          </Stack>
        </Group>
        <Badge color={situacao.cor} variant="light">
          {situacao.texto}
        </Badge>
      </Group>

      <Group gap="sm">
        <Button variant="default" onClick={() => setAcao('nome')}>
          Editar nome
        </Button>
        <Button variant="default" onClick={() => setAcao('senha')}>
          Resetar senha
        </Button>
        <Button
          variant="default"
          c={cliente.ativo ? 'red.8' : undefined}
          onClick={() => setAcao('bloqueio')}
        >
          {cliente.ativo ? 'Bloquear' : 'Desbloquear'}
        </Button>
        <Button variant="default" c="red.8" onClick={() => setAcao('exclusao')}>
          Excluir
        </Button>
        <Button variant="default" component={Link} to={`/?cliente=${cliente.id}`}>
          Ver no dashboard
        </Button>
      </Group>

      {cliente.ativo && <CodigoDiagnostico clienteId={cliente.id} />}

      <HistoricoDiagnosticos clienteId={cliente.id} />

      <Modal opened={acao === 'nome'} onClose={fechar} title="Editar nome">
        <EditarNome
          cliente={cliente}
          aoFechar={fechar}
          aoSalvar={() => {
            fechar()
            recarregar()
          }}
        />
      </Modal>

      <Confirmacao
        aberto={acao === 'senha'}
        titulo="Resetar senha"
        texto="Uma nova senha temporária será gerada e o cliente será desconectado do app. Ele vai entrar com a nova senha e criar uma definitiva."
        rotulo="Resetar senha"
        aoFechar={fechar}
        aoConfirmar={resetar}
      />

      <Confirmacao
        aberto={acao === 'bloqueio'}
        titulo={cliente.ativo ? 'Bloquear cliente' : 'Desbloquear cliente'}
        texto={
          cliente.ativo
            ? 'O cliente será desconectado do app e não conseguirá entrar até ser desbloqueado. O histórico é mantido.'
            : 'O cliente volta a conseguir entrar no app com a senha que já tinha.'
        }
        rotulo={cliente.ativo ? 'Bloquear' : 'Desbloquear'}
        cor={cliente.ativo ? 'red' : undefined}
        aoFechar={fechar}
        aoConfirmar={() => alternarBloqueio(cliente.ativo)}
      />

      <Confirmacao
        aberto={acao === 'exclusao'}
        titulo="Excluir cliente"
        texto="A conta deste cliente e todos os diagnósticos dele serão apagados. Isso não pode ser desfeito."
        rotulo="Excluir"
        cor="red"
        aoFechar={fechar}
        aoConfirmar={excluir}
      />

      <Modal
        opened={senha !== null}
        onClose={() => setSenha(null)}
        title="Nova senha temporária"
        closeOnClickOutside={false}
        closeOnEscape={false}
      >
        {senha && <SenhaTemporaria senha={senha} aoConcluir={() => setSenha(null)} />}
      </Modal>
    </Stack>
  )
}

type PropsEditarNome = { cliente: Cliente; aoFechar: () => void; aoSalvar: () => void }

function EditarNome({ cliente, aoFechar, aoSalvar }: PropsEditarNome) {
  const [nome, setNome] = useState(cliente.nome)
  const [erro, setErro] = useState<string | null>(null)
  const [salvando, setSalvando] = useState(false)
  const nomeNovo = nome.trim()

  async function salvar(evento: FormEvent<HTMLFormElement>) {
    evento.preventDefault()
    setErro(null)
    setSalvando(true)
    try {
      await alterarNome(cliente.id, nomeNovo)
      notifications.show({ color: 'turquesa', message: 'Nome atualizado.' })
      aoSalvar()
    } catch (falha) {
      setErro((falha as Error).message)
    } finally {
      setSalvando(false)
    }
  }

  return (
    <form onSubmit={salvar}>
      <Stack>
        <TextInput
          label="Nome"
          required
          maxLength={120}
          data-autofocus
          value={nome}
          onChange={(evento) => setNome(evento.currentTarget.value)}
        />
        {erro && <Alert color="red">{erro}</Alert>}
        <Group justify="flex-end">
          <Button variant="default" onClick={aoFechar}>
            Cancelar
          </Button>
          <Button type="submit" loading={salvando} disabled={!nomeNovo || nomeNovo === cliente.nome}>
            Salvar
          </Button>
        </Group>
      </Stack>
    </form>
  )
}
