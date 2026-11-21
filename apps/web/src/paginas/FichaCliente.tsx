// Ficha do cliente: dados, situação e as ações do operador (editar nome, resetar senha, bloquear e excluir).

import { Alert, Anchor, Badge, Button, Center, Group, Loader, Modal, Paper, Stack, Text, TextInput, Title } from '@mantine/core'
import { notifications } from '@mantine/notifications'
import { useEffect, useState, type FormEvent } from 'react'
import { Link, useNavigate, useParams } from 'react-router'
import CodigoDiagnostico from '../componentes/CodigoDiagnostico'
import Confirmacao from '../componentes/Confirmacao'
import SenhaTemporaria from '../componentes/SenhaTemporaria'
import { COLUNAS_CLIENTE, situacaoDe, type Cliente } from '../lib/clientes'
import { mascararCpf } from '../lib/cpf'
import { chamarFuncao } from '../lib/funcoes'
import { supabase } from '../lib/supabase'
import { useTempoReal } from '../lib/useTempoReal'

type Acao = 'nome' | 'senha' | 'bloqueio' | 'exclusao'

export default function FichaCliente() {
  const { id = '' } = useParams()
  const navegar = useNavigate()
  const [cliente, setCliente] = useState<Cliente | null>(null)
  const [carregando, setCarregando] = useState(true)
  const [falhou, setFalhou] = useState(false)
  const [versao, setVersao] = useState(0)
  const [acao, setAcao] = useState<Acao | null>(null)
  const [senha, setSenha] = useState<string | null>(null)

  useEffect(() => {
    let atual = true
    supabase
      .from('clientes')
      .select(COLUNAS_CLIENTE)
      .eq('id', id)
      .maybeSingle()
      .then(({ data, error }) => {
        if (!atual) return
        setFalhou(Boolean(error))
        setCliente(data as Cliente | null)
        setCarregando(false)
      })
    return () => {
      atual = false
    }
  }, [id, versao])

  const fechar = () => setAcao(null)
  const recarregar = () => setVersao((atual) => atual + 1)

  useTempoReal('clientes', `id=eq.${id}`, recarregar)

  async function resetarSenha() {
    const resposta = await chamarFuncao<{ senha_temporaria: string }>('resetar-senha', { cliente_id: id })
    fechar()
    setSenha(resposta.senha_temporaria)
    recarregar()
  }

  async function alternarBloqueio(bloquear: boolean) {
    await chamarFuncao('bloquear-cliente', { cliente_id: id, bloquear })
    fechar()
    notifications.show({ color: 'teal', message: bloquear ? 'Cliente bloqueado.' : 'Cliente desbloqueado.' })
    recarregar()
  }

  async function excluir() {
    await chamarFuncao('excluir-cliente', { cliente_id: id })
    notifications.show({ color: 'teal', message: 'Cliente excluído.' })
    navegar('/clientes', { replace: true })
  }

  const voltar = (
    <Anchor component={Link} to="/clientes">
      ← Voltar para clientes
    </Anchor>
  )

  if (carregando) {
    return (
      <Center py="xl">
        <Loader />
      </Center>
    )
  }
  if (falhou || !cliente) {
    return (
      <Stack>
        {voltar}
        <Alert color={falhou ? 'red' : 'yellow'}>
          {falhou ? 'Não foi possível carregar o cliente.' : 'Cliente não encontrado. Ele pode ter sido excluído.'}
        </Alert>
      </Stack>
    )
  }

  const situacao = situacaoDe(cliente)

  return (
    <Stack>
      {voltar}

      <Paper withBorder p="lg" radius="md">
        <Stack gap="xs">
          <Group justify="space-between">
            <Title order={2}>{cliente.nome}</Title>
            <Badge color={situacao.cor} variant="light" size="lg">
              {situacao.texto}
            </Badge>
          </Group>
          <Text ff="monospace" c="dimmed">
            CPF {mascararCpf(cliente.cpf)}
          </Text>
        </Stack>
      </Paper>

      <Group>
        <Button variant="light" onClick={() => setAcao('nome')}>
          Editar nome
        </Button>
        <Button variant="light" onClick={() => setAcao('senha')}>
          Resetar senha
        </Button>
        <Button variant="light" color={cliente.ativo ? 'orange' : 'teal'} onClick={() => setAcao('bloqueio')}>
          {cliente.ativo ? 'Bloquear' : 'Desbloquear'}
        </Button>
        <Button variant="light" color="red" onClick={() => setAcao('exclusao')}>
          Excluir
        </Button>
      </Group>

      {cliente.ativo && <CodigoDiagnostico clienteId={cliente.id} />}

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
        aoConfirmar={resetarSenha}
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
        cor={cliente.ativo ? 'orange' : 'teal'}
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
    const { error } = await supabase
      .from('clientes')
      .update({ nome: nomeNovo })
      .eq('id', cliente.id)
      .select('id')
      .single()
    setSalvando(false)
    if (error) {
      setErro('Não foi possível salvar o nome. Tente de novo em instantes.')
      return
    }
    notifications.show({ color: 'teal', message: 'Nome atualizado.' })
    aoSalvar()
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
